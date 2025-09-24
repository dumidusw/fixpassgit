# Pass Git Repository Repair Tools

Two bash scripts to diagnose and fix corrupted Git repositories in [pass](https://www.passwordstore.org/) password stores.

## 🚨 Problem

If you're experiencing errors like these when using `pass edit`:

```bash
error: object file .git/objects/9e/761b94bd6885bbf27dbbfaf1a36cb93dcaf919 is empty
error: object file .git/objects/9e/761b94bd6885bbf27dbbfaf1a36cb93dcaf919 is empty
fatal: bad object HEAD
```

Or if `pass edit` works fine with top-level entries but fails with nested folders (like `Email/Personal/entry`), you likely have Git repository corruption.

## 📋 What's Included

- **`fix_pass_git.sh`** - Attempts to repair corruption while preserving Git history
- **`reinitialize_pass_git.sh`** - Nuclear option that creates a fresh repository (preserves all passwords)

## 🛠️ Installation

1. Download both scripts to your system
2. Make them executable:
   ```bash
   chmod +x fix_pass_git.sh reinitialize_pass_git.sh
   ```

## 🚀 Usage

### Step 1: Try Repair First
```bash
./fix_pass_git.sh
```

This script:
- ✅ **Creates automatic backup** of your password store
- 🔍 **Diagnoses** the corruption issues
- 🧹 **Removes empty Git objects** 
- 🔧 **Repairs HEAD references**
- 🗃️ **Optimizes repository** with git gc and repack
- ✅ **Tests the fix** to verify it worked

**Best for:** Preserving your Git history, branches, and commit messages.

### Step 2: If Repair Fails, Reinitialize
```bash
./reinitialize_pass_git.sh
```

This script:
- ✅ **Creates additional backup**
- 💣 **Removes corrupted .git directory**
- 🆕 **Creates fresh Git repository**
- 💾 **Preserves ALL password files**
- ✅ **Tests the fix** with nested entries

**Best for:** Guaranteed fix when repair isn't enough.

## ⚠️ Safety Features

- **Automatic backups** created before any changes
- **Interactive prompts** - asks before making destructive changes
- **Colored output** - easy to see what's happening
- **Comprehensive testing** - verifies fixes work
- **Zero password loss** - all GPG files are preserved

## 🔍 Common Scenarios

### Scenario 1: Repair Works
```bash
$ ./fix_pass_git.sh
=== Pass Git Repository Repair Tool ===
✅ Backup created: ~/.password-store.backup.20241201-143022
✅ Removed empty objects  
✅ Git repository is now working!
✅ Pass edit is working!
```

### Scenario 2: Need Reinitialization  
```bash
$ ./fix_pass_git.sh
⚠️  Pass edit still has issues
You may need to investigate further or reinitialize

$ ./reinitialize_pass_git.sh
✅ Fresh git repository created
✅ All password files preserved
✅ Pass edit is working with nested entries!
```

## 🐛 Why Does This Happen?

Git repository corruption in pass stores commonly occurs due to:

- **Interrupted operations** - Ctrl+C during `pass edit`, system crashes
- **Development branches** - Detached HEAD states, complex git history
- **File system issues** - Power outages, disk problems, out of space
- **Nested folder complexity** - More complex git operations in deep directories

Pass edit operations are particularly vulnerable because they:
- Create temporary files
- Perform encryption/decryption
- Automatically commit via Git
- Handle complex path resolution

## 📁 What Gets Preserved vs. Lost

### Always Preserved ✅
- **All password files** (.gpg files)
- **Directory structure** 
- **All your actual passwords**

### Lost in Reinitialization ❌
- **Git commit history**
- **Branch information** 
- **Git tags and metadata**

### Preserved in Repair ✅
- **Everything above PLUS:**
- **Git commit history**
- **Branches and tags**
- **All Git metadata**

## 🔧 Manual Diagnosis

You can check if you have this issue:

```bash
# Test with a nested entry
cd ~/.password-store
EDITOR=echo pass edit Email/Personal/some-entry

# If you see git object errors, you need these scripts
```

## 📋 Requirements

- **pass** - The standard Unix password manager
- **git** - Git version control system  
- **bash** - Bourne Again Shell
- **Standard Unix tools** - find, grep, awk, etc.

## 🤝 Contributing

Found these scripts helpful? Consider:
- Reporting issues or improvements
- Sharing with other pass users experiencing corruption
- Contributing additional diagnostic features

## 📜 License

These scripts are provided as-is to help the pass community. Use at your own discretion and always backup your data.

## ⚡ Quick Reference

```bash
# Quick fix sequence
./fix_pass_git.sh           # Try repair first
./reinitialize_pass_git.sh  # If repair fails

# Check if you need these scripts
EDITOR=echo pass edit path/to/nested/entry

# Find your password store
echo $PASSWORD_STORE_DIR    # Custom location
ls ~/.password-store        # Default location
```

## 🆘 Emergency Recovery

If something goes wrong:

1. **Backups are created automatically** - look for directories like:
   - `~/.password-store.backup.YYYYMMDD-HHMMSS`
   - `~/.password-store.backup.reinit.YYYYMMDD-HHMMSS`

2. **Restore from backup:**
   ```bash
   rm -rf ~/.password-store
   cp -r ~/.password-store.backup.YYYYMMDD-HHMMSS ~/.password-store
   ```

3. **Your passwords are always safe** - they're just GPG-encrypted files

---

*These tools were developed to solve Git corruption issues that specifically affect pass edit operations in nested directories. They've been tested with various corruption scenarios and provide a reliable way to restore full pass functionality.*
