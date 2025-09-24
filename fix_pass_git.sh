#!/bin/bash

# Pass Git Repository Repair Script
# Fixes corrupted git repository in password store
# Usage: ./fix_pass_git.sh

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
print_header() {
    echo -e "\n${BLUE}=== $1 ===${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

# Check if pass is installed
if ! command -v pass >/dev/null 2>&1; then
    print_error "Pass is not installed. Please install it first."
    exit 1
fi

# Determine password store directory
PASS_STORE="${PASSWORD_STORE_DIR:-$HOME/.password-store}"

print_header "Pass Git Repository Repair Tool"
echo "Password store location: $PASS_STORE"
echo

# Check if password store exists
if [[ ! -d "$PASS_STORE" ]]; then
    print_error "Password store directory does not exist: $PASS_STORE"
    print_info "Run 'pass init [your-gpg-id]' first"
    exit 1
fi

# Check if it's a git repository
if [[ ! -d "$PASS_STORE/.git" ]]; then
    print_warning "Password store is not a git repository"
    echo "This is normal if you haven't enabled git integration."
    echo "Would you like to initialize git for your password store? (y/n)"
    read -r response
    if [[ "$response" =~ [yY] ]]; then
        cd "$PASS_STORE"
        git init
        git add .
        git commit -m "Initial commit - password store"
        print_success "Git repository initialized"
        exit 0
    else
        print_info "No git repository to repair. Exiting."
        exit 0
    fi
fi

cd "$PASS_STORE" || exit 1

print_header "Creating Backup"
BACKUP_DIR="$PASS_STORE.backup.$(date +%Y%m%d-%H%M%S)"
cp -r "$PASS_STORE" "$BACKUP_DIR"
print_success "Backup created: $BACKUP_DIR"

print_header "Diagnosing Git Repository"

# Check git status
echo "Checking git repository health..."
if git status >/dev/null 2>&1; then
    print_success "Git repository appears healthy"
    print_info "If you're still getting errors, they might be intermittent"
    echo "Current status:"
    git status --short
    exit 0
else
    print_warning "Git repository has issues"
fi

# Check for empty objects
print_header "Checking for Empty Git Objects"
empty_objects=$(find .git/objects -type f -size 0 2>/dev/null)
empty_count=$(echo "$empty_objects" | grep -c . || echo 0)

if [[ $empty_count -gt 0 ]]; then
    print_warning "Found $empty_count empty object files:"
    echo "$empty_objects"
    echo
    echo "Remove empty objects? (y/n)"
    read -r response
    if [[ "$response" =~ [yY] ]]; then
        find .git/objects -type f -size 0 -delete
        print_success "Removed empty objects"
    fi
else
    print_success "No empty objects found"
fi

print_header "Running Git File System Check"
echo "Running 'git fsck --full'..."
if git fsck --full --no-dangling > fsck_output.log 2>&1; then
    print_success "File system check passed"
else
    print_warning "File system check found issues:"
    head -10 fsck_output.log
    echo "Full output saved to fsck_output.log"
fi

print_header "Checking HEAD Reference"
if [[ -f .git/HEAD ]]; then
    head_content=$(cat .git/HEAD)
    echo "Current HEAD: $head_content"
    
    if git symbolic-ref HEAD >/dev/null 2>&1; then
        current_branch=$(git symbolic-ref --short HEAD)
        print_success "HEAD is properly attached to branch: $current_branch"
    else
        print_warning "HEAD is detached or corrupted"
        
        # Try to fix HEAD
        echo "Attempting to fix HEAD..."
        
        # Check for available branches
        if git show-ref --quiet refs/heads/main; then
            echo "ref: refs/heads/main" > .git/HEAD
            print_success "Reset HEAD to main branch"
        elif git show-ref --quiet refs/heads/master; then
            echo "ref: refs/heads/master" > .git/HEAD
            print_success "Reset HEAD to master branch"
        else
            # Try to recover from reflog
            if [[ -f .git/logs/HEAD ]]; then
                latest_commit=$(tail -1 .git/logs/HEAD 2>/dev/null | awk '{print $2}')
                if [[ -n "$latest_commit" ]] && git cat-file -e "$latest_commit" 2>/dev/null; then
                    git update-ref HEAD "$latest_commit"
                    print_success "Recovered HEAD from reflog: $latest_commit"
                fi
            fi
        fi
    fi
else
    print_error "HEAD file is missing"
    # Try to create a basic HEAD
    if git show-ref --quiet refs/heads/main; then
        echo "ref: refs/heads/main" > .git/HEAD
    elif git show-ref --quiet refs/heads/master; then
        echo "ref: refs/heads/master" > .git/HEAD
    fi
fi

print_header "Repository Cleanup and Optimization"
echo "Running repository cleanup..."

# Clean up loose objects and optimize
if git gc --aggressive --prune=now >/dev/null 2>&1; then
    print_success "Repository cleanup completed"
else
    print_warning "Repository cleanup had issues"
fi

# Repack objects
if git repack -Ad >/dev/null 2>&1; then
    print_success "Repository repacking completed"
else
    print_warning "Repository repacking had issues"
fi

print_header "Testing Repository Health"
if git status >/dev/null 2>&1; then
    print_success "Git repository is now working!"
    echo "Current branch: $(git branch --show-current 2>/dev/null || echo "detached")"
    echo "Recent commits:"
    git log --oneline -3 2>/dev/null || echo "No commits accessible"
else
    print_error "Repository is still corrupted"
    echo
    print_header "Nuclear Option: Reinitialize Git Repository"
    echo "This will preserve all your password files but lose git history."
    echo "Proceed with reinitialization? (y/n)"
    read -r response
    if [[ "$response" =~ [yY] ]]; then
        rm -rf .git
        git init
        git add .
        git commit -m "Reinitialize after corruption repair"
        print_success "Git repository reinitialized"
    else
        print_info "Repository left as-is. Manual intervention may be required."
        exit 1
    fi
fi

print_header "Testing Pass Integration"
echo "Testing pass git integration..."
if pass git status >/dev/null 2>&1; then
    print_success "Pass git integration working"
else
    print_warning "Pass git integration still has issues"
fi

print_header "Final Test"
echo "Testing the original failing operation..."
echo "Running: EDITOR=echo pass edit [test-entry]"

# Find a test entry to use
test_entry=""
for entry in $(find . -name "*.gpg" -type f | head -3); do
    entry_name="${entry#./}"
    entry_name="${entry_name%.gpg}"
    if [[ "$entry_name" == *"/"* ]]; then  # Prefer nested entries
        test_entry="$entry_name"
        break
    fi
done

if [[ -n "$test_entry" ]]; then
    echo "Testing with entry: $test_entry"
    if EDITOR=echo pass edit "$test_entry" >/dev/null 2>&1; then
        print_success "Pass edit is working!"
    else
        print_warning "Pass edit still has issues"
        echo "You may need to investigate further or reinitialize"
    fi
else
    print_info "No test entries found, manual testing required"
fi

print_header "Repair Complete"
print_success "Git repository repair process finished"
echo "Backup location: $BACKUP_DIR"
echo "Log file: fsck_output.log (if created)"
echo
echo "Next steps:"
echo "1. Test your passfzf script with nested folder editing"
echo "2. If issues persist, consider the reinitialization option"
echo "3. Keep the backup until you're sure everything works"
