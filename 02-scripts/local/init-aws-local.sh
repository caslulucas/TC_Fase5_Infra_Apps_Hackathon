#!/bin/sh
set -eu

echo "Waiting for DynamoDB Local..."

until aws \
  --endpoint-url=http://dynamodb-local:8000 \
  dynamodb list-tables \
  --region us-east-1 \
  >/dev/null 2>&1
do
  sleep 2
done

TABLE_EXISTS="$(aws \
  --endpoint-url=http://dynamodb-local:8000 \
  dynamodb list-tables \
  --region us-east-1 \
  --query "TableNames[?@=='SolidaryTechVolunteers'] | [0]" \
  --output text)"

if [ "$TABLE_EXISTS" != "SolidaryTechVolunteers" ]; then
  echo "Creating DynamoDB table..."

  aws \
    --endpoint-url=http://dynamodb-local:8000 \
    dynamodb create-table \
    --table-name SolidaryTechVolunteers \
    --attribute-definitions \
      AttributeName=volunteer_id,AttributeType=S \
      AttributeName=ngo_id,AttributeType=N \
    --key-schema \
      AttributeName=volunteer_id,KeyType=HASH \
    --global-secondary-indexes \
      '[
        {
          "IndexName": "ngo_id-index",
          "KeySchema": [
            {
              "AttributeName": "ngo_id",
              "KeyType": "HASH"
            }
          ],
          "Projection": {
            "ProjectionType": "ALL"
          },
          "ProvisionedThroughput": {
            "ReadCapacityUnits": 5,
            "WriteCapacityUnits": 5
          }
        }
      ]' \
    --provisioned-throughput \
      ReadCapacityUnits=5,WriteCapacityUnits=5 \
    --region us-east-1 \
    >/dev/null
else
  echo "DynamoDB table already exists."
fi
echo "Checking DynamoDB GSI..."

INDEX_EXISTS="$(aws \
  --endpoint-url=http://dynamodb-local:8000 \
  dynamodb describe-table \
  --table-name SolidaryTechVolunteers \
  --region us-east-1 \
  --query "Table.GlobalSecondaryIndexes[?IndexName=='ngo_id-index'] | [0].IndexName" \
  --output text)"

if [ "$INDEX_EXISTS" != "ngo_id-index" ]; then
  echo "Creating ngo_id-index..."

  aws \
    --endpoint-url=http://dynamodb-local:8000 \
    dynamodb update-table \
    --table-name SolidaryTechVolunteers \
    --attribute-definitions \
      AttributeName=ngo_id,AttributeType=N \
    --global-secondary-index-updates \
      '[{
        "Create": {
          "IndexName": "ngo_id-index",
          "KeySchema": [
            {
              "AttributeName": "ngo_id",
              "KeyType": "HASH"
            }
          ],
          "Projection": {
            "ProjectionType": "ALL"
          },
          "ProvisionedThroughput": {
            "ReadCapacityUnits": 5,
            "WriteCapacityUnits": 5
          }
        }
      }]' \
    --region us-east-1 \
    >/dev/null
else
  echo "ngo_id-index already exists."
fi

echo "Waiting for ngo_id-index..."

until [ "$(aws \
  --endpoint-url=http://dynamodb-local:8000 \
  dynamodb describe-table \
  --table-name SolidaryTechVolunteers \
  --region us-east-1 \
  --query "Table.GlobalSecondaryIndexes[?IndexName=='ngo_id-index'] | [0].IndexStatus" \
  --output text)" = "ACTIVE" ]
do
  sleep 2
done

echo "ngo_id-index is ACTIVE."
echo "Local AWS resources initialized."
