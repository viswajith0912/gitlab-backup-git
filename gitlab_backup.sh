
GITLAB_URL="https://gitlab.com"
PRIVATE_TOKEN="glpat-9DldTvNNDEMARBFsmbsNFm86MQp1OmhuNjh4Cw.01.1210hhbzg"
PROJECT_IDS=("75644851" "75644882" "75644906") 

BACKUP_DATE=$(date +%Y-%m-%d)
BACKUP_ROOT="/home/viswajith.a@bridge-delivery.com/gitlab_backups"
BACKUP_DIR="${BACKUP_ROOT}/${BACKUP_DATE}"

MAX_RETRIES=5
SLEEP_INTERVAL=10

mkdir -p "$BACKUP_DIR"

echo "starting gitlab backup"
echo "date: $BACKUP_DATE"
echo "backup directory: $BACKUP_DIR"

create_export() {
  local project_id=$1
  echo " Starting export for project ID: $project_id"

  response=$(curl -s --request POST \
    --header "PRIVATE-TOKEN: $PRIVATE_TOKEN" \
    "${GITLAB_URL}/api/v4/projects/${project_id}/export")

  if echo "$response" | grep -q '"message":"202'; then
    echo " Export request accepted for project $project_id"
  elif echo "$response" | grep -q 'already_in_progress'; then
    echo " Export already in progress for $project_id"
  else
    echo " Failed to trigger export for project $project_id"
    echo "$response"
    return 1
  fi
  return 0
}


check_export_status() {
  local project_id=$1
  local retries=0
  local MAX_WAIT_MINUTES=20 
  local SLEEP_INTERVAL=15 


  while [ $retries -lt $MAX_RETRIES ]; do
    status=$(curl -s --header "PRIVATE-TOKEN: $PRIVATE_TOKEN" \
      "${GITLAB_URL}/api/v4/projects/${project_id}/export" | jq -r '.export_status')

    if [[ "$status" == "finished" ]]; then
      echo " Export completed for project $project_id"
      return 0
    elif [[ "$status" == "failed" ]]; then
      echo " Export failed for $project_id"
      return 1
    else
      echo " Status: $status (retry $((retries+1))/$MAX_RETRIES)"
      sleep $SLEEP_INTERVAL
      ((retries++))
    fi
  done

  echo " Export timed out for project $project_id"
  return 1
}


download_backup() {
  local project_id=$1

  project_info=$(curl -s --header "PRIVATE-TOKEN: $PRIVATE_TOKEN" \
    "${GITLAB_URL}/api/v4/projects/${project_id}")

  repo_name=$(echo "$project_info" | jq -r '.path')

  if [[ -z "$repo_name" ]]; then
    echo "Could not fetch repo name for project ID $project_id"
    echo "Response: $project_info"
    return 1
  fi

  output_path="${BACKUP_DIR}/${repo_name}.tar.gz"

  echo "Downloading backup for ${repo_name}..."

  curl -sL --fail --header "PRIVATE-TOKEN: $PRIVATE_TOKEN" \
    --output "$output_path" \
    "${GITLAB_URL}/api/v4/projects/${project_id}/export/download"

  if [[ $? -eq 0 ]]; then
    echo "Backup saved: $output_path"
  else
    echo "File not found after download for ${repo_name}"
  fi
}

for project_id in "${PROJECT_IDS[@]}"; do
  create_export "$project_id" || continue
  check_export_status "$project_id" && download_backup "$project_id"
done

echo " All backups completed. Files saved in: $BACKUP_DIR"
