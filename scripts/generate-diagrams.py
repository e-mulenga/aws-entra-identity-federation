#!/usr/bin/env python3
"""Generate architecture/diagrams/*.png (pip install diagrams; needs graphviz `dot`).

Colour convention:
  blue  = consumed from the AWS Enterprise Landing Zone (read via remote state, never recreated)
  amber = created by this repository
  grey  = outside AWS (Microsoft Entra ID)
"""
import os

from diagrams import Cluster, Diagram, Edge
from diagrams.aws.general import Users
from diagrams.aws.management import Cloudtrail, Organizations, SystemsManager
from diagrams.aws.security import IAM, IAMRole, SecurityHub
from diagrams.aws.storage import S3
from diagrams.onprem.client import User
from diagrams.onprem.vcs import Github
from diagrams.azure.identity import ActiveDirectory

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "architecture", "diagrams")
os.makedirs(OUT, exist_ok=True)
LZ = {"bgcolor": "#E8F0FE", "pencolor": "#1A73E8", "style": "rounded", "fontsize": "13"}
NEW = {"bgcolor": "#FFF4E0", "pencolor": "#FF9900", "style": "rounded", "fontsize": "13"}
EXT = {"bgcolor": "#F1F3F4", "pencolor": "#5F6368", "style": "rounded", "fontsize": "13"}
DR = {"bgcolor": "#EAF7EA", "pencolor": "#2E7D32", "style": "rounded", "fontsize": "13"}
G = {"fontsize": "20", "pad": "0.5", "nodesep": "0.6", "ranksep": "0.9"}


def d(name, title, direction="LR"):
    return Diagram(title, filename=os.path.join(OUT, name), show=False, direction=direction, graph_attr=G, outformat="png")


with d("executive-architecture", "Entra ID to AWS: executive view"):
    people = Users("Engineers, auditors,\nsecurity reviewers")
    with Cluster("Microsoft Entra ID", graph_attr=EXT):
        entra = ActiveDirectory("Single sign-on, MFA,\nConditional Access, PIM")
    with Cluster("Landing Zone (consumed)", graph_attr=LZ):
        idc = Organizations("IAM Identity Center\ninstance + permission sets")
    with Cluster("This repository (created)", graph_attr=NEW):
        asg = IAM("Group to permission set\nassignments")
    people >> entra >> Edge(label="SAML") >> idc
    entra >> Edge(label="SCIM groups") >> idc
    asg >> idc

with d("landing-zone-integration", "Landing Zone integration: consumed vs created"):
    with Cluster("Landing Zone (consumed - never recreated)", graph_attr=LZ):
        inst = Organizations("identity_center_instance_arn\nidentity_center_store_id")
        ps = IAMRole("identity_center_permission_set_arns\nAdministrator, Developer,\nReadOnly, SecurityAuditor")
        trail = Cloudtrail("CloudTrail")
        sh = SecurityHub("Security Hub, key_strategy")
        state = S3("Remote state\n(contract_schema_version 2)")
    with Cluster("This repository (created)", graph_attr=NEW):
        asg = IAM("aws_ssoadmin_account_assignment\n(per Entra group)")
        fb = IAMRole("Optional IAM SAML fallback\n+ permission boundary")
    state >> Edge(label="terraform_remote_state") >> asg
    inst >> asg
    ps >> asg
    trail - Edge(style="dotted") - asg

with d("sign-in-flow", "Sign-in flow (SAML)"):
    user = User("User")
    with Cluster("Microsoft Entra ID", graph_attr=EXT):
        entra = ActiveDirectory("Authenticate + MFA\nissue SAML assertion")
    with Cluster("Landing Zone IAM Identity Center", graph_attr=LZ):
        portal = Organizations("Access portal")
        ps = IAMRole("Permission set role\nin the target account")
    trail = Cloudtrail("CloudTrail\n(user identity in session)")
    user >> Edge(label="1 open portal") >> portal
    portal >> Edge(label="2 redirect") >> entra
    entra >> Edge(label="3 assertion") >> portal
    portal >> Edge(label="4 role session") >> ps
    ps >> trail

with d("provisioning-flow", "Provisioning flow (SCIM) and assignment"):
    with Cluster("Microsoft Entra ID", graph_attr=EXT):
        grp = ActiveDirectory("Groups and members\nassigned to the app")
    with Cluster("Landing Zone IAM Identity Center", graph_attr=LZ):
        store = Organizations("Identity store\n(users, groups)")
    with Cluster("This repository (created)", graph_attr=NEW):
        asg = IAM("Assignment: group ->\npermission set -> account")
    grp >> Edge(label="SCIM (delta sync)") >> store
    store >> Edge(label="group_id lookup") >> asg
    asg >> Edge(label="account assignment") >> store

with d("security-architecture", "Security architecture and controls"):
    with Cluster("Microsoft Entra ID", graph_attr=EXT):
        ca = ActiveDirectory("MFA, Conditional Access,\nPIM for the admin group")
    with Cluster("Landing Zone (consumed)", graph_attr=LZ):
        idc = Organizations("Identity Center\nshort sessions, permission sets")
        trail = Cloudtrail("CloudTrail")
        sh = SecurityHub("Security Hub")
    with Cluster("This repository (created)", graph_attr=NEW):
        asg = IAM("Group-only assignments\n(no user assignments)")
        bnd = IAM("Fallback roles capped by a\npermission boundary + Region deny")
    ca >> idc
    asg >> idc
    idc >> trail >> sh
    bnd - Edge(style="dotted") - idc

with d("disaster-recovery-diagram", "Disaster recovery and break-glass"):
    with Cluster("af-south-1 (primary)", graph_attr=LZ):
        a = Organizations("Identity Center\ninstance Region")
    with Cluster("eu-west-1 (DR Region)", graph_attr=DR):
        b = Organizations("Identity Center\nadditional Region (optional)")
    with Cluster("Outside the identity chain", graph_attr=NEW):
        bg = IAMRole("Emergency access outside Entra\n(owned by the account owners)")
    a >> Edge(label="Identity Center Region\nreplication (roadmap)") >> b
    bg - Edge(style="dotted") - a

with d("regional-placement", "Regional placement (Ireland rule)"):
    with Cluster("af-south-1 (Cape Town)", graph_attr=NEW):
        sso = Organizations("IAM Identity Center\nassignments + IAM")
    with Cluster("eu-west-1 (Ireland)", graph_attr=DR):
        note = SystemsManager("No resources:\nall services available in af-south-1")
    sso - Edge(style="dotted") - note

with d("delivery-flow", "Delivery flow (CI and deployment)"):
    dev = Github("Pull request")
    with Cluster("GitHub Actions", graph_attr=EXT):
        ci = Github("fmt, validate,\ntests")
        sec = Github("tfsec, Checkov, Trivy,\nGitleaks, Bandit")
    with Cluster("Deployment", graph_attr=NEW):
        tf = IAM("scripts/tf.sh <env> apply")
    with Cluster("Landing Zone (consumed)", graph_attr=LZ):
        st = S3("State bucket")
    dev >> ci >> sec >> tf
    tf >> Edge(label="remote state") >> st
