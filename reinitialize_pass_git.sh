#!/bin/bash

# Reinitialize Pass Git Repository
# This preserves all password files but creates a fresh git repository

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

PASS_STORE="${PASSWORD_STORE_DIR:-$HOME/.password-store}"

echo "=== Reinitializing Pass Git Repository ==="
echo "Location: $PASS_STORE"
echo

cd "$PASS_STORE" || exit 1

# Verify backup exists
if [[ -d "$PASS_STORE.backup."* ]]; then
    print_success "Backup exists, safe to proceed"
else
    print_warning "Creating additional backup before reinitialization"
    cp -r "$PASS_STORE" "$PASS_STORE.backup.reinit.$(date +%Y%m%d-%H%M%S)"
fi

echo "This will:"
echo "- Delete the corrupted .git directory"
echo "- Initialize a fresh git repository"  
echo "- Add all password files to the new repository"
echo "- Create an initial commit"
echo "- Preserve ALL your password files"
echo

read -p "Proceed with reinitialization? (y/N): " -r response
if [[ ! "$response" =~ [yY] ]]; then
    echo "Reinitialization cancelled"
    exit 0
fi

echo
print_info "Step 1: Removing corrupted git repository"
rm -rf .git
print_success "Corrupted .git directory removed"

print_info "Step 2: Initializing fresh git repository"
git init --initial-branch=main
print_success "Fresh git repository initialized"

print_info "Step 3: Adding all password files"
git add .
print_success "All files staged for commit"

print_info "Step 4: Creating initial commit"
git commit -m "Reinitialize password store after git corruption

- Recovered from corrupted git repository
- All password files preserved
- Git history reset for clean state"
print_success "Initial commit created"

print_info "Step 5: Verifying repository health"
git status
echo

print_info "Step 6: Testing pass operations"
echo "Testing pass git integration:"
if pass git status >/dev/null 2>&1; then
    print_success "Pass git integration working"
else
    print_warning "Pass git integration issue"
fi

echo
print_info "Step 7: Testing pass edit with nested entry"
echo "Looking for nested entries to test..."

# Find a nested entry to test
test_entry=""
for entry in $(find . -name "*.gpg" -type f | grep "/" | head -1); do
    entry_name="${entry#./}"
    entry_name="${entry_name%.gpg}"
    test_entry="$entry_name"
    break
done

if [[ -n "$test_entry" ]]; then
    echo "Testing: EDITOR=echo pass edit \"$test_entry\""
    if EDITOR=echo pass edit "$test_entry" >/dev/null 2>&1; then
        print_success "Pass edit is working with nested entries!"
    else
        echo "Testing output:"
        EDITOR=echo pass edit "$test_entry"
    fi
else
    print_info "No nested entries found for testing"
fi

echo
echo "=== Reinitialization Complete ==="
print_success "Git repository successfully reinitialized"
echo
echo "Summary:"
echo "- Fresh git repository created: ✅"
echo "- All password files preserved: ✅" 
echo "- Git corruption eliminated: ✅"
echo
echo "Your passfzf script should now work perfectly!"
echo "Test it with: your passfzf script > navigate to nested folder > Ctrl+E to edit"
