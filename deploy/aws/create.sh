#!/bin/bash
# Creates the Paper Rabbit backend on AWS: EC2 (Docker + Caddy HTTPS) and a
# private RDS PostgreSQL database. Run once from the repo root with AWS CLI v2.
# Costs about $31/month in ap-south-1 at on-demand prices.
set -euo pipefail
# Stop Git Bash on Windows rewriting names like /paper-rabbit/... into C:/ paths.
export MSYS_NO_PATHCONV=1
REGION=${REGION:-ap-south-1}
TAG='Key=Project,Value=paper-rabbit'
# Strip CR so IDs stay clean when the AWS CLI runs on Windows (Git Bash).
A() { aws --region "$REGION" --output text "$@" | tr -d ''; }
# Windows-native tools need C:/... paths, not /tmp/...
winpath() { cygpath -m "$1" 2>/dev/null || echo "$1"; }

VPC=$(A ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[0].VpcId')

API_SG=$(A ec2 create-security-group --group-name paper-rabbit-api-sg \
  --description "Paper Rabbit API: HTTP and HTTPS from anywhere" --vpc-id "$VPC" \
  --tag-specifications "ResourceType=security-group,Tags=[{$TAG}]" --query GroupId)
for port in 80 443; do
  A ec2 authorize-security-group-ingress --group-id "$API_SG" --protocol tcp --port $port --cidr 0.0.0.0/0 >/dev/null
done

DB_SG=$(A ec2 create-security-group --group-name paper-rabbit-db-sg \
  --description "Paper Rabbit DB: PostgreSQL from the API server only" --vpc-id "$VPC" \
  --tag-specifications "ResourceType=security-group,Tags=[{$TAG}]" --query GroupId)
A ec2 authorize-security-group-ingress --group-id "$DB_SG" --protocol tcp --port 5432 \
  --source-group "$API_SG" >/dev/null

# Random DB password, kept only in SSM Parameter Store (never printed).
PASSWORD=$(python -c "import secrets,string;print(''.join(secrets.choice(string.ascii_letters+string.digits) for _ in range(32)))")
A ssm put-parameter --name /paper-rabbit/db-password --type SecureString \
  --value "$PASSWORD" --tags "$TAG" >/dev/null

DB_INPUT=$(mktemp)
trap 'rm -f "$DB_INPUT"' EXIT
python - "$(winpath "$DB_INPUT")" "$PASSWORD" "$DB_SG" <<'PY'
import json, sys
path, password, sg = sys.argv[1:]
json.dump({
  "DBInstanceIdentifier": "paper-rabbit-db",
  "Engine": "postgres",
  "DBInstanceClass": "db.t4g.micro",
  "AllocatedStorage": 20,
  "StorageType": "gp3",
  "StorageEncrypted": True,
  "DBName": "paper_rabbit",
  "MasterUsername": "paper_rabbit",
  "MasterUserPassword": password,
  "VpcSecurityGroupIds": [sg],
  "PubliclyAccessible": False,
  "MultiAZ": False,
  "BackupRetentionPeriod": 7,
  "Tags": [{"Key": "Project", "Value": "paper-rabbit"}],
}, open(path, "w"))
PY
A rds create-db-instance --cli-input-json "file://$(winpath "$DB_INPUT")" >/dev/null
unset PASSWORD

# Instance role: SSM Session Manager access plus reading the DB password.
ACCOUNT=$(A sts get-caller-identity --query Account)
aws iam create-role --role-name paper-rabbit-ec2-role --tags "$TAG" \
  --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}' >/dev/null
aws iam attach-role-policy --role-name paper-rabbit-ec2-role \
  --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
aws iam put-role-policy --role-name paper-rabbit-ec2-role --policy-name read-db-password \
  --policy-document "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"ssm:GetParameter\",\"Resource\":\"arn:aws:ssm:$REGION:$ACCOUNT:parameter/paper-rabbit/db-password\"}]}"
aws iam create-instance-profile --instance-profile-name paper-rabbit-ec2-profile >/dev/null
aws iam add-role-to-instance-profile --instance-profile-name paper-rabbit-ec2-profile \
  --role-name paper-rabbit-ec2-role

# Fixed public IP, so the sslip.io hostname (and HTTPS certificate) never changes.
read -r ALLOC IP <<<"$(A ec2 allocate-address --domain vpc \
  --tag-specifications "ResourceType=elastic-ip,Tags=[{$TAG}]" --query '[AllocationId,PublicIp]')"
DOMAIN="${IP//./-}.sslip.io"

echo "Waiting for the database (about 5-10 minutes)..."
A rds wait db-instance-available --db-instance-identifier paper-rabbit-db
DB_HOST=$(A rds describe-db-instances --db-instance-identifier paper-rabbit-db \
  --query 'DBInstances[0].Endpoint.Address')

USER_DATA=$(mktemp)
sed -e "s/__REGION__/$REGION/" -e "s/__DB_HOST__/$DB_HOST/" -e "s/__DOMAIN__/$DOMAIN/" \
  deploy/aws/user-data.sh > "$USER_DATA"
AMI=$(A ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
  --query Parameter.Value)
sleep 10  # new instance profiles take a few seconds to become usable
INSTANCE=$(A ec2 run-instances --image-id "$AMI" --instance-type t3.micro \
  --security-group-ids "$API_SG" --iam-instance-profile Name=paper-rabbit-ec2-profile \
  --metadata-options HttpTokens=required \
  --block-device-mappings 'DeviceName=/dev/xvda,Ebs={VolumeSize=12,VolumeType=gp3,Encrypted=true}' \
  --user-data "file://$(winpath "$USER_DATA")" \
  --tag-specifications "ResourceType=instance,Tags=[{$TAG},{Key=Name,Value=paper-rabbit-api}]" \
  --query 'Instances[0].InstanceId')
rm -f "$USER_DATA"
A ec2 wait instance-running --instance-ids "$INSTANCE"
A ec2 associate-address --instance-id "$INSTANCE" --allocation-id "$ALLOC" >/dev/null

echo "Instance: $INSTANCE"
echo "API URL:  https://$DOMAIN  (ready about 10 minutes after boot)"
