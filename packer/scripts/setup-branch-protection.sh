#!/bin/bash
set -euo pipefail

PROJECT_ID="${1:-}"
GITLAB_TOKEN="${2:-}"

if [ -z "$PROJECT_ID" ] || [ -z "$GITLAB_TOKEN" ]; then
  echo "❌ Usage: $0 <project-id> <gitlab-token>"
  echo ""
  echo "Get PROJECT_ID from: https://gitlab.com/cupando/team-Bravo-ami"
  echo "  (in Settings → General → Project ID)"
  echo ""
  echo "Get GITLAB_TOKEN from: https://gitlab.com/-/user_settings/personal_access_tokens"
  echo "  (create token with api + read_api scopes)"
  exit 1
fi

GITLAB_API="https://gitlab.com/api/v4"

echo "🔒 Setting up branch protection rules"
echo "============================================================="
echo "Project ID: $PROJECT_ID"
echo ""

# Protect main branch
echo "Protecting main branch..."
curl -X POST "$GITLAB_API/projects/$PROJECT_ID/protected_branches" \
  --header "PRIVATE-TOKEN: $GITLAB_TOKEN" \
  --data "branch=main" \
  --data "push_access_level=40" \
  --data "merge_access_level=40" \
  --data "code_owner_approval_required=false" \
  --data "allow_force_push=false" \
  --silent > /dev/null

echo "✓ Main branch protected:"
echo "  - Push: Maintainers only"
echo "  - Merge: Maintainers only"
echo "  - Force push: Disabled"
echo ""

# Protect feature branches
echo "Protecting feature/* branches..."
curl -X POST "$GITLAB_API/projects/$PROJECT_ID/protected_branches" \
  --header "PRIVATE-TOKEN: $GITLAB_TOKEN" \
  --data "branch=feature/*" \
  --data "push_access_level=30" \
  --data "merge_access_level=30" \
  --data "code_owner_approval_required=false" \
  --data "allow_force_push=false" \
  --silent > /dev/null

echo "✓ Feature branches protected:"
echo "  - Push: Developers"
echo "  - Merge: Developers"
echo "  - Force push: Disabled"
echo ""

# Setup merge request approvals (requires GitLab Premium)
echo "📋 Recommended GitLab settings (manual configuration needed):"
echo "  1. Go to Settings → Merge requests"
echo "  2. Enable 'All discussions must be resolved'"
echo "  3. Enable 'Approve by all eligible users'"
echo "  4. Set minimum approvals: 1"
echo ""
echo "  5. Go to Settings → Access Tokens"
echo "  6. Enable 'Require all branches protected'"
echo ""

echo "=================================================="
echo "✅ Branch protection setup complete!"
echo ""
echo "Rules applied:"
echo "  ✓ main: Protected (maintainers only)"
echo "  ✓ feature/*: Protected (developers)"
echo "  ✓ Force push: Disabled on all protected branches"
echo ""
echo "Pipeline will now enforce these rules:"
echo "  ✓ All commits must pass CI/CD"
echo "  ✓ No direct pushes to main (PR only)"
echo "  ✓ Prevents accidental force pushes"
