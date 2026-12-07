# NixOS config
```
 ███▄    █  ██▓▒██   ██▒ ▒█████    ██████ 
 ██ ▀█   █ ▓██▒▒▒ █ █ ▒░▒██▒  ██▒▒██    ▒ 
▓██  ▀█ ██▒▒██▒░░  █   ░▒██░  ██▒░ ▓██▄   
▓██▒  ▐▌██▒░██░ ░ █ █ ▒ ▒██   ██░  ▒   ██▒
▒██░   ▓██░░██░▒██▒ ▒██▒░ ████▓▒░▒██████▒▒
░ ▒░   ▒ ▒ ░▓  ▒▒ ░ ░▓ ░░ ▒░▒░▒░ ▒ ▒▓▒ ▒ ░
░ ░░   ░ ▒░ ▒ ░░░   ░▒ ░  ░ ▒ ▒░ ░ ░▒  ░ ░
   ░   ░ ░  ▒ ░ ░    ░  ░ ░ ░ ▒  ░  ░  ░  
         ░  ░   ░    ░      ░ ░        ░  

```

Flake-based NixOS + Home Manager configuration for the `nixbook` laptop.

## Secrets

Secrets are managed with [sops-nix](https://github.com/Mic92/sops-nix) using
[age](https://github.com/FiloSottile/age) encryption. The encrypted file has
**two recipients**, and either one can decrypt it on its own:

| Recipient | Used for | Where the private key lives |
| --- | --- | --- |
| **`nixbook-sops`** (age key derived from an SSH key) | Automatic decryption at login via sops-nix | `~/.ssh/nixbook-sops` |
| **YubiKey** (`age-plugin-yubikey`, PIV applet) | Me editing, re-keying, and recovering secrets | Inside the YubiKey. It can't be exported |

- Encrypted file: `users/conor/secrets.yaml`
- Rules and public keys: `.sops.yaml` (both age recipients are listed there)
- Automatic decryption (at login, via Home Manager): `~/.ssh/nixbook-sops`
- Editing: a YubiKey identity stub in `~/.config/sops/age/keys.txt`

The encrypted file is safe to commit. It is **useless without one of the two
private keys**, so both must be backed up (see below). Either key alone can
decrypt and re-encrypt, so losing one is recoverable. Losing both is not.

## The `nixbook-sops` SSH key

| File                        | Purpose                                      |
| --------------------------- | -------------------------------------------- |
| `~/.ssh/nixbook-sops`       | Private key (ed25519, **no passphrase**)     |
| `~/.ssh/nixbook-sops.pub`   | Public key (optional, used to derive age pubkey) |

Requirements:

- Must be **ed25519**. `ssh-to-age` does not support other key types here.
- Must have **no passphrase**, because sops-nix decrypts non-interactively at activation.
- Must be named exactly `nixbook-sops`. `home.nix` references this path:

  ```nix
  sops.age.sshKeyPaths = [ "${config.home.homeDirectory}/.ssh/nixbook-sops" ];
  ```

### Where the backups live

- USB drive: `<fill in label/location>`
- Bitwarden: `<fill in item name>` (private key stored as an SSH key item or secure note)

Keep at least one backup offline. If this key is lost, decrypt with the YubiKey,
rotate to a new key (see "Rotating keys"), and rebuild. If **both** this key and
the YubiKey are lost, the contents of `secrets.yaml` are unrecoverable and you
must re-create the secrets from scratch.

## The YubiKey age key

The YubiKey holds a separate key in its PIV applet, created by
[`age-plugin-yubikey`](https://github.com/str4d/age-plugin-yubikey). It is
independent of the FIDO2/resident SSH keys on the same YubiKey, so it does not
touch them.

- The private key is generated on the device and **cannot be exported**.
- The recipient (`age1yubikey1...`) is public and is listed in `.sops.yaml`.
- Every decrypt asks for the PIN and a touch, so it only works with the key in hand.
- sops-nix **cannot** use it at login (nobody is there to enter the PIN). That is
  what `nixbook-sops` is for.

### One-time setup

Already done on the original YubiKey. Only repeat this for a new or replacement key.

```bash
# age-plugin-yubikey needs a PIN-protected TDES management key
ykman piv access change-management-key -a TDES --protect

# change the default PIN (123456) while you're here
ykman piv access change-pin

age-plugin-yubikey --generate   # pick a slot, and a touch policy of cached or always
age-plugin-yubikey --list       # prints the age1yubikey1... recipient
```

Add the recipient to `.sops.yaml`:

```yaml
keys:
  - &yubikey age1yubikey1q...          # from --list
  - &nixbook age1...                   # ssh-to-age of ~/.ssh/nixbook-sops.pub
creation_rules:
  - path_regex: users/conor/secrets\.yaml$
    key_groups:
      - age:
          - *yubikey
          - *nixbook
```

Then re-encrypt for the new recipient list (run it with a key that can already
decrypt, either `nixbook-sops` or an existing YubiKey):

```bash
sops updatekeys users/conor/secrets.yaml
```

## Bootstrapping a new machine

There are two separate jobs, and a machine may need only one of them.

### A. The machine must decrypt secrets itself (sops-nix at login)

It needs the `nixbook-sops` private key. Place it **before** the first
`nixos-rebuild switch` if you can. If you rebuild first, the system builds fine
but the secrets won't decrypt until the key is in place (see step 4).

#### 1. Create the SSH directory

```bash
mkdir -p ~/.ssh
chmod 700 ~/.ssh
```

#### 2. Copy the private key into place

**From a USB drive:**

```bash
# find and mount the drive (adjust device name)
lsblk
sudo mkdir -p /mnt/usb
sudo mount /dev/sdX1 /mnt/usb

cp /mnt/usb/nixbook-sops ~/.ssh/nixbook-sops

sudo umount /mnt/usb
```

**From Bitwarden:**

Either copy the key from the Bitwarden app or web vault and paste it into the
file, or use the CLI:

```bash
nix shell nixpkgs#bitwarden-cli
bw login
export BW_SESSION="$(bw unlock --raw)"

# if stored as a secure note:
bw get notes "<item name>" > ~/.ssh/nixbook-sops

# if stored as an attachment:
bw get attachment nixbook-sops --itemid "<item id>" --output ~/.ssh/nixbook-sops
```

Make sure the file ends with a trailing newline and keeps the
`-----BEGIN OPENSSH PRIVATE KEY-----` / `-----END OPENSSH PRIVATE KEY-----` lines intact.

#### 3. Fix permissions and regenerate the public key

```bash
chmod 600 ~/.ssh/nixbook-sops
ssh-keygen -y -f ~/.ssh/nixbook-sops > ~/.ssh/nixbook-sops.pub
chmod 644 ~/.ssh/nixbook-sops.pub
```

If `ssh-keygen -y` prompts for a passphrase, the key is the wrong one. It must
be passphrase-less.

#### 4. Verify, then rebuild

Check that the derived age public key matches the `nixbook` entry in `.sops.yaml`:

```bash
nix shell nixpkgs#ssh-to-age -c ssh-to-age < ~/.ssh/nixbook-sops.pub
```

Check that decryption works:

```bash
SOPS_AGE_KEY="$(nix shell nixpkgs#ssh-to-age -c ssh-to-age -private-key -i ~/.ssh/nixbook-sops)" \
  nix shell nixpkgs#sops -c sops -d users/conor/secrets.yaml
```

Then rebuild:

```bash
sudo nixos-rebuild switch --flake .#nixbook
```

If the key was placed after the rebuild, restart the Home Manager sops service
instead of logging out:

```bash
systemctl --user restart sops-nix
ls /run/user/$(id -u)/secrets/
```

### B. I want to edit secrets from this machine (YubiKey)

Nothing secret has to be copied. The private key stays on the YubiKey, and the
machine only needs an **identity stub** that points at it.

1. Install `sops` (recent enough to support age plugins), `age` and
   `age-plugin-yubikey`. They are in the shared Home Manager config, so a rebuild
   covers it. On NixOS also set `services.pcscd.enable = true;`, because the
   plugin talks to the YubiKey through it.
2. Plug in the YubiKey and create the stub:

   ```bash
   mkdir -p ~/.config/sops/age
   age-plugin-yubikey --identity >> ~/.config/sops/age/keys.txt
   ```

   If several YubiKeys are plugged in, add `--serial <serial>`. On macOS sops
   defaults to `~/Library/Application Support/sops/age/keys.txt` unless
   `XDG_CONFIG_HOME` is set. If sops can't find the file, point it there with
   `export SOPS_AGE_KEY_FILE=<path>`.
3. Check that `age-plugin-yubikey --list` matches the `yubikey` recipient in `.sops.yaml`.
4. Test (a PIN prompt and a touch prompt are expected, and it must run in a terminal):

   ```bash
   sops -d users/conor/secrets.yaml
   ```

**Do not run `age-plugin-yubikey --generate` on a new computer.** That creates a
different key on the YubiKey, and existing secrets won't decrypt with it.
`--identity` only reads what is already there. The stub is not secret.

## Editing secrets

Either identity works, and `keys.txt` can hold both. sops tries each one.

**With the YubiKey** (preferred): add the stub as in section B above.

**With the SSH-derived key** (no YubiKey needed, e.g. on `nixbook`):

```bash
mkdir -p ~/.config/sops/age
nix shell nixpkgs#ssh-to-age -c ssh-to-age -private-key -i ~/.ssh/nixbook-sops \
  >> ~/.config/sops/age/keys.txt
chmod 600 ~/.config/sops/age/keys.txt
```

Then edit:

```bash
sops users/conor/secrets.yaml
```

Remember to `git add` (or track in jj) the file, or the flake won't see it.

## Rotating keys

### Rotating `nixbook-sops`

1. Generate a new key: `ssh-keygen -t ed25519 -N "" -f ~/.ssh/nixbook-sops-new`
2. Get its age public key: `ssh-to-age < ~/.ssh/nixbook-sops-new.pub`
3. Add the new age key to `.sops.yaml` next to the old one.
4. Re-encrypt: `sops updatekeys users/conor/secrets.yaml`
5. Swap the new key into `~/.ssh/nixbook-sops`, rebuild, confirm secrets decrypt.
6. Remove the old key from `.sops.yaml`, run `sops updatekeys` again, and update backups.

### Replacing the YubiKey

1. On the new YubiKey, run the one-time setup above (management key, PIN, `--generate`).
2. Add its recipient to `.sops.yaml` (keep the old one until the swap is done).
3. Run `sops updatekeys users/conor/secrets.yaml` with a key that can still decrypt.
4. Run `age-plugin-yubikey --identity` with the new key and update `keys.txt`.
5. Remove the old recipient from `.sops.yaml` and run `sops updatekeys` again.

## Troubleshooting

| Symptom | Likely cause |
| --- | --- |
| `no identity matched any of the recipients` | The recipient in `.sops.yaml` doesn't match the key you're using. Re-check the `ssh-to-age` output, or `age-plugin-yubikey --list` for the YubiKey |
| `sops-nix` service fails at login | Key missing, wrong name, or wrong permissions (must be `600`) |
| `ssh-to-age` errors on the key | Key isn't ed25519, or has a passphrase |
| Secret files missing in `/run/user/<uid>/secrets/` | Service hasn't run; restart `sops-nix` as above |
| Flake can't find `secrets.yaml` | File isn't tracked by git/jj |
| `malformed recipient` / unknown `age1yubikey` prefix | `sops` is too old for age plugins |
| `age-plugin-yubikey: command not found` | The plugin isn't on `PATH` for sops |
| No YubiKey found / smart card errors | `pcscd` isn't running (NixOS), or the key isn't plugged in |
| `Custom unprotected non-TDES management keys are not supported` | Run `ykman piv access change-management-key -a TDES --protect` |

## Work Machines
1. No secrets ever.
2. Work shell functions and aliases can be added at `~/.config/zsh/work.sh`. Nixos ensures the file exists, but does not write over an existing file.

## TODOs
- [ ] Move as many of the homebrew packages to nix as possible
- [ ] Add `homebrew.autoUpdate.cleanup = "zap";` once the package / app split is better
- [ ] More credentials in sops
- [ ] Have nix manage the existence of `work.sh` used above while still allowing for rewrites.

