# ✅ Rclone Sync Check per Android (Termux) e remote compatibili S3

🇬🇧 [English version](README.md)

Controlla che tutte le foto e i video della cartella Fotocamera del tuo Android siano
davvero sul remote (Cubbit o qualsiasi storage compatibile S3 / backend rclone),
confrontando **percorso e dimensione** di ogni file.

È il compagno di [rcloneS3termux](https://github.com/Supersimmons/rcloneS3termux):
riconosce le cartelle `AAAA/MM/` create da `sync.sh` e legge lo stesso file di configurazione.

## 🔧 Funzionalità

- 🔎 Segnala i file **mancanti** sul remote e quelli con **dimensione diversa**
- 📅 Funziona con la struttura `ANNO/MESE/` di `sync.sh` (un file conta come presente in qualsiasi cartella mese), oppure con una copia piatta (`-f`)
- ℹ️ Conta i file presenti solo sul remote (normale: `sync.sh` non cancella mai) senza considerarli errori
- 📄 Salva l'elenco completo in un file di report
- ⚡ Elenca entrambi i lati con rclone, senza un comando per ogni file: veloce anche con migliaia di file
- 🚦 Codice di uscita `0` se è tutto caricato, `1` se manca qualcosa, `2` in caso di errore: utilizzabile in altri script

## 🚀 Installazione

```sh
pkg install rclone
termux-setup-storage
curl -LO https://raw.githubusercontent.com/Supersimmons/Rclone-Sync-Check/main/sync_check.sh
chmod +x sync_check.sh
```

Se usi già `sync.sh` non c'è niente da configurare: `SRC` e `DEST` vengono letti da
`~/.config/rclone-s3-uploader.conf`. Altrimenti crea quel file:

```sh
DEST="s3remote:tuo-bucket/cartella"
# SRC="$HOME/storage/dcim/Camera"
# REPORT="$HOME/storage/shared/S3_files_missing.txt"
# LAYOUT=flat                  # il remote è una copia diretta di SRC, senza cartelle AAAA/MM
```

Ognuna di queste impostazioni si può passare anche come variabile d'ambiente, es. `DEST=altro:bucket ./sync_check.sh`.

## ▶️ Utilizzo

```sh
./sync_check.sh       # controlla
./sync_check.sh -f    # controlla una copia piatta (senza cartelle AAAA/MM)
./sync_check.sh -h    # aiuto
```

Esempio di output:

```
⏳ Listing files on the phone and on the remote...

📱 Phone (/data/data/com.termux/files/home/storage/dcim/Camera): 1024 file(s), 1.87 GB
☁️ Remote (s3remote:tuo-bucket/cartella): 1030 file(s), 1.90 GB

❌ Missing on remote: 1
   IMG_20240504_123456.jpg
⚠️ Different size: 1
   VID_20240503_223011.mp4  (phone: 10485760 B, remote: 5242880 B)
ℹ️ 8 file(s) only on the remote (normal: deleted from the phone, sync.sh never deletes)
📄 Report saved to: /data/data/com.termux/files/home/storage/shared/S3_files_missing.txt
```

Per sistemare i file mancanti basta rilanciare `sync.sh`.

## ⚠️ Note

- I file vengono confrontati per percorso e dimensione, non per contenuto: due file diversi
  con la stessa dimensione sono considerati uguali.
- Con la struttura per data non viene controllato il mese: un file è "presente" se si trova in una qualsiasi cartella `AAAA/MM/`.
- I file `.trashed-*` e `.pending-*` (cestino di Android / scritture in corso) vengono ignorati.

## 🤝 Contribuire

Issue e pull request sono benvenute.

## 📄 Licenza

MIT
