#!/bin/bash
# Rebuilds the API on the server from the latest main branch (no SSH needed).
set -euo pipefail
# Stop Git Bash on Windows rewriting names like /paper-rabbit/... into C:/ paths.
export MSYS_NO_PATHCONV=1
REGION=${REGION:-ap-south-1}
INSTANCE=$(aws --region "$REGION" ec2 describe-instances --output text \
  --filters Name=tag:Name,Values=paper-rabbit-api Name=instance-state-name,Values=running \
  --query 'Reservations[0].Instances[0].InstanceId')
aws --region "$REGION" ssm send-command --instance-ids "$INSTANCE" \
  --document-name AWS-RunShellScript --parameters 'commands=["/opt/paper-rabbit/deploy.sh"]' \
  --query Command.CommandId --output text
