
import requests
import os
from datetime import date

GITLAB_URL = "https://gitlab.com"
PRIVATE_TOKEN = "glpat-9DldTvNNDEMARBFsmbsNFm86MQp1OmhuNjh4Cw.01.1210hhbzg"
NAMESPACE = "viswajith.a-group"  

BACKUP_DIR = f"/home/viswajith.a@bridge-delivery.com/gitlab_backups/{date.today().strftime('%Y-%m-%d')}"
HEADERS = {'Private-Token': PRIVATE_TOKEN}

def get_existing_project_id(project_name):
    """Check if a project with this name already exists in the namespace."""
    url = f"{GITLAB_URL}/api/v4/projects/{NAMESPACE}%2F{project_name}"
    response = requests.get(url, headers=HEADERS)

    if response.status_code == 200:
        return response.json()['id']
    return None

def delete_project(project_id):
    """Delete an existing project by ID."""
    url = f"{GITLAB_URL}/api/v4/projects/{project_id}"
    response = requests.delete(url, headers=HEADERS)

    if response.status_code == 202:
        print(f"Deleted existing project (ID: {project_id})")
    else:
        print(f"Failed to delete project {project_id}")
        print(response.text)

def import_project(file_name):
    project_name = os.path.splitext(file_name)[0].split(".")[0]
    file_path = os.path.join(BACKUP_DIR, file_name)

    if not os.path.exists(file_path):
        print(f" File not found: {file_path}")
        return

    existing_id = get_existing_project_id(project_name)
    if existing_id:
        print(f"Project '{project_name}' already exists. Deleting it first...")
        delete_project(existing_id)

    url = f"{GITLAB_URL}/api/v4/projects/import"
    headers = {'Private-Token': PRIVATE_TOKEN}
    data = {'path': project_name, 'namespace': NAMESPACE}

    print(f" Importing {file_name} → {project_name} ...")
    with open(file_path, "rb") as f:
        files = {"file": f}
        response = requests.post(url, headers=headers, data=data, files=files)

    if response.status_code in (200, 201):
        print(f" Successfully imported: {project_name}")
    else:
        print(f" Failed to import {project_name}")
        print(f"Status: {response.status_code}")
        print(f"Response: {response.text}")


def main():
    if not os.path.isdir(BACKUP_DIR):
        print(f" Backup folder not found: {BACKUP_DIR}")
        return

    backup_files = [f for f in os.listdir(BACKUP_DIR) if f.endswith(".tar.gz")]
    if not backup_files:
        print(f" No backup files found in {BACKUP_DIR}")
        return

    print(f" Found {len(backup_files)} backup(s) in {BACKUP_DIR}")
    for file_name in backup_files:
        import_project(file_name)


if __name__ == "__main__":
    main()
