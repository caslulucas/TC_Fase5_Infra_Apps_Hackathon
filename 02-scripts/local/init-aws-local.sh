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

echo "Local AWS resources initialized."
