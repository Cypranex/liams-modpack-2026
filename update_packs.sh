#!/bin/bash

# Exit immediately if any command fails
set -e 

# Save the current branch to return to it when finished
ORIGINAL_BRANCH=$(git branch --show-current)

refresh_pack() {
    local base_branch=$1
    echo "Refreshing packwiz..."
    packwiz refresh
    git add pack.toml index.toml

    if ! git diff --cached --quiet; then
        echo "Committing updated hashes..."
        git commit -m "chore: auto-refresh packwiz after merging $base_branch"
    else
        echo "No TOML changes detected after refresh."
    fi
}

# Ensure local main is fully up to date
echo "Updating main..."
git checkout main
git pull --ff-only origin main

for BRANCH in "max-graphics" "max-performance"; do
    echo -e "\n========================================"
    echo "Updating $BRANCH"
    echo "========================================"
    
    git checkout "$BRANCH"
    git pull --ff-only origin "$BRANCH"
    
    # Keep the generated TOML from this branch during the merge, then regenerate it.
    echo "Merging main into $BRANCH..."
    git -c merge.ours.driver=true merge main --no-edit
    refresh_pack main

    echo "Pushing $BRANCH..."
    git push origin "$BRANCH"
done

# Update steam-deck after max-performance so it inherits the latest performance defaults.
echo -e "\n========================================"
echo "Updating steam-deck"
echo "========================================"

git fetch --prune origin
git checkout steam-deck
# The branch may exist locally before its first publication.
if git show-ref --verify --quiet refs/remotes/origin/steam-deck; then
    git merge --ff-only origin/steam-deck
fi

echo "Merging max-performance into steam-deck..."
git -c merge.ours.driver=true merge max-performance --no-edit
refresh_pack max-performance

echo "Pushing steam-deck..."
git push origin steam-deck

# Update local-admin (Local Only)
echo -e "\n========================================"
echo "Updating local-admin (Local Only)"
echo "========================================"

git checkout local-admin

# Merge max-graphics without opening an editor
echo "Merging max-graphics into local-admin..."
git -c merge.ours.driver=true merge max-graphics --no-edit

# Refresh packwiz metadata
echo "Refreshing packwiz..."
packwiz refresh

# Stage the core TOML files
git add pack.toml index.toml

# Commit the refreshed files only if they actually changed
if ! git diff --cached --quiet; then
    echo "Committing updated hashes..."
    git commit -m "chore: auto-refresh packwiz after merging max-graphics"
else
    echo "No TOML changes detected after refresh."
fi

echo "Skipping push for local-admin."

# Update local-admin-2 from main (Local Only)
echo -e "\n========================================"
echo "Updating local-admin-2 (Local Only)"
echo "========================================"

git checkout local-admin-2

echo "Merging main into local-admin-2..."
git -c merge.ours.driver=true merge main --no-edit

echo "Refreshing packwiz..."
packwiz refresh

git add pack.toml index.toml

if ! git diff --cached --quiet; then
    echo "Committing updated hashes..."
    git commit -m "chore: auto-refresh packwiz after merging main"
else
    echo "No TOML changes detected after refresh."
fi

echo "Skipping push for local-admin-2."

# Return to where you started
echo -e "\n========================================"
echo "Done! Returning to $ORIGINAL_BRANCH."
git checkout "$ORIGINAL_BRANCH"
