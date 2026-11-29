#!/bin/bash

# Exit immediately if any command fails
set -e 

# Save the current branch to return to it when finished
ORIGINAL_BRANCH=$(git branch --show-current)

# Ensure local main is fully up to date
echo "Updating main..."
git fetch --prune origin
git checkout main
git merge --ff-only origin/main

# Update max-performance before steam-deck, which inherits its handheld-friendly defaults.
for BRANCH in "max-graphics" "max-performance" "steam-deck"; do
    echo -e "\n========================================"
    echo "Updating $BRANCH"
    echo "========================================"
    
    git checkout "$BRANCH"
    BASE_BRANCH=main
    if [[ "$BRANCH" == steam-deck ]]; then
        BASE_BRANCH=max-performance
    fi

    # Allow the first push of an existing local steam-deck branch.
    if [[ "$BRANCH" != steam-deck ]] || git show-ref --verify --quiet refs/remotes/origin/steam-deck; then
        git merge --ff-only "origin/$BRANCH"
    fi

    # Keep the generated TOML from this branch during the merge, then regenerate it.
    echo "Merging $BASE_BRANCH into $BRANCH..."
    git -c merge.ours.driver=true merge "$BASE_BRANCH" --no-edit
    
    # Refresh packwiz metadata
    echo "Refreshing packwiz..."
    packwiz refresh
    
    # Stage the core TOML files
    git add pack.toml index.toml
    
    # Commit the refreshed files only if they actually changed
    if ! git diff --cached --quiet; then
        echo "Committing updated hashes..."
        git commit -m "chore: auto-refresh packwiz after merging $BASE_BRANCH"
    else
        echo "No TOML changes detected after refresh."
    fi
    
    # Push to GitHub
    echo "Pushing $BRANCH..."
    git push origin "$BRANCH"
done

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
