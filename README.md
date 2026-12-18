# ✅ Rclone Sync Check for Android (Termux) & S3-Compatible Remotes

🇮🇹 [Versione italiana](README.it.md)

Checks that every photo and video in your Android Camera folder is really on the remote
(Cubbit or any S3-compatible / rclone backend), comparing **path and size** of each file.

It is the companion of [rcloneS3termux](https://github.com/Supersimmons/rcloneS3termux):
it understands the `YYYY/MM/` folders created by `sync.sh` and reads the same config file.

## 🔧 Features

- 🔎 Reports files **missing** on the remote and files with a **different size**
- 📅 Works with the `YEAR/MONTH/` layout of `sync.sh` (a file counts as present in any month folder), or with a flat mirror (`-f`)
- ℹ️ Counts files that exist only on the remote (normal: `sync.sh` never deletes) without treating them as errors
- 📄 Saves the full list to a report file
- ⚡ Lists both sides with rclone, no per-file commands: fast even with thousands of files
- 🚦 Exit code `0` if everything is uploaded, `1` if something is missing, `2` on errors: usable in scripts

## 🚀 Setup

```sh
pkg install rclone
termux-setup-storage
curl -LO https://raw.githubusercontent.com/Supersimmons/Rclone-Sync-Check/main/sync_check.sh
chmod +x sync_check.sh
```

If you already use `sync.sh`, there is nothing to configure: `SRC` and `DEST` are read from
`~/.config/rclone-s3-uploader.conf`. Otherwise create that file:

```sh
DEST="s3remote:your-bucket/folder"
# SRC="$HOME/storage/dcim/Camera"
# REPORT="$HOME/storage/shared/S3_files_missing.txt"
# LAYOUT=flat                  # remote mirrors SRC directly, no YYYY/MM folders
```

Any of these can also be passed as environment variables, e.g. `DEST=other:bucket ./sync_check.sh`.

## ▶️ Usage

```sh
./sync_check.sh       # check
./sync_check.sh -f    # check a flat mirror (no YYYY/MM folders)
./sync_check.sh -h    # help
```

Example output:

```
⏳ Listing files on the phone and on the remote...

📱 Phone (/data/data/com.termux/files/home/storage/dcim/Camera): 1024 file(s), 1.87 GB
☁️ Remote (s3remote:your-bucket/folder): 1030 file(s), 1.90 GB

❌ Missing on remote: 1
   IMG_20240504_123456.jpg
⚠️ Different size: 1
   VID_20240503_223011.mp4  (phone: 10485760 B, remote: 5242880 B)
ℹ️ 8 file(s) only on the remote (normal: deleted from the phone, sync.sh never deletes)
📄 Report saved to: /data/data/com.termux/files/home/storage/shared/S3_files_missing.txt
```

To fix what is missing, just run `sync.sh` again.

## ⚠️ Notes

- Files are compared by path and size, not by content: two different files with the same size
  are considered equal.
- In the dated layout the month folder is not checked: a file is "present" if it is in any `YYYY/MM/`.
- `.trashed-*` and `.pending-*` files (Android recycle bin / pending writes) are ignored.

## 🤝 Contributing

Issues and pull requests are welcome.

## 📄 License

MIT
