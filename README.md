# 🔐 Laboratório de Força Bruta com Medusa e Kali Linux

Projeto prático do Bootcamp **DIO** — simulação de ataques de força bruta (brute force) contra serviços comuns (FTP, aplicação web e SMB) em um ambiente 100% controlado e isolado, utilizando **Kali Linux** e **Medusa**, com o objetivo de entender as técnicas de ataque e, principalmente, as medidas de mitigação.

> ⚠️ **Aviso legal:** todos os testes aqui descritos foram realizados em um laboratório isolado (rede host-only, sem acesso à internet ou a qualquer rede de produção), contra máquinas virtuais **intencionalmente vulneráveis** (Metasploitable2 e DVWA), criadas especificamente para fins educacionais. Realizar ataques de força bruta contra sistemas de terceiros sem autorização explícita é crime (Lei 12.737/2012 — Lei Carolina Dieckmann, e Art. 154-A do Código Penal). Use este material **apenas em ambientes próprios e controlados**.

---

## 📋 Sobre o projeto

Este repositório documenta a construção de um laboratório de segurança ofensiva para exercitar, na prática, ataques de dicionário/força bruta contra três serviços diferentes:

1. **FTP** (Metasploitable2) — força bruta direta via linha de comando;
2. **Formulário web de login** (DVWA) — automação de tentativas via requisição HTTP POST;
3. **SMB** (Metasploitable2) — *password spraying* com enumeração prévia de usuários.

A ideia não é só "rodar o comando e ver a senha aparecer", mas entender **por que** o ataque funciona, **quais condições** o tornam viável (senhas fracas, ausência de bloqueio de conta, ausência de rate limiting, usuários previsíveis) e **como mitigar** cada um desses cenários.

---

## 🎯 Objetivos de aprendizagem

- Compreender o funcionamento de ataques de força bruta em diferentes protocolos/serviços (FTP, HTTP, SMB);
- Utilizar o Kali Linux e o Medusa para auditoria de segurança em ambiente controlado;
- Praticar reconhecimento de rede e enumeração de serviços com Nmap;
- Documentar processos técnicos de forma clara, reprodutível e estruturada;
- Reconhecer vulnerabilidades comuns (senhas fracas, falta de *lockout*, falta de rate limiting, enumeração de usuários) e propor medidas de mitigação;
- Usar o GitHub como portfólio técnico.

---

## 🖥️ Ambiente de laboratório

### Topologia

```
                         Rede Interna / Host-Only (VirtualBox)
                                 192.168.56.0/24

   ┌───────────────────────┐                      ┌───────────────────────────┐
   │   Kali Linux           │                      │   Metasploitable2          │
   │   (Atacante)           │  ───────────────▶    │   (Alvo: FTP, SMB, DVWA*)  │
   │   192.168.56.101       │                      │   192.168.56.102           │
   └───────────────────────┘                      └───────────────────────────┘
```

\* O DVWA pode rodar tanto dentro do próprio Metasploitable2 (via `/var/www/dvwa`, se disponível) quanto em uma VM separada (ex.: via Docker `vulnerables/web-dvwa`). Ajuste o IP conforme sua configuração.

### Máquinas virtuais

| Máquina | Função | Sistema | Observações |
|---|---|---|---|
| Kali Linux | Atacante | Kali rolling | Ferramentas: Nmap, Medusa, enum4linux |
| Metasploitable2 | Alvo | Ubuntu 8.04 (vulnerável) | Usuário padrão `msfadmin:msfadmin` |
| DVWA | Alvo (web) | Qualquer Linux + Apache/MySQL/PHP ou Docker | Nível de segurança configurado em **Low** para o exercício |

### Configuração de rede (VirtualBox)

1. Criar uma rede **Host-Only** em *Arquivo → Gerenciador de Rede Hospedeiro Apenas* (ex.: `vboxnet0`, range `192.168.56.0/24`);
2. Em cada VM (Kali e Metasploitable2): **Configurações → Rede → Adaptador 1 → Conectado a: Rede Exclusiva do Hospedeiro (Host-Only)**;
3. Isso garante que o tráfego de ataque **nunca saia para a internet ou para a rede local real**;
4. Confirmar os IPs atribuídos com `ip a` (Kali) e `ifconfig` (Metasploitable2, que usa `net-tools`).

---

## 🛠️ Ferramentas utilizadas

- **Kali Linux** — distribuição voltada a testes de segurança;
- **Medusa** — ferramenta de força bruta paralela, suporta múltiplos protocolos (FTP, SSH, HTTP/web-form, SMB, etc.);
- **Nmap** — reconhecimento e descoberta de serviços/portas abertas;
- **enum4linux / rpcclient** — enumeração de usuários via SMB;
- **Metasploitable2** — máquina intencionalmente vulnerável, usada como alvo de FTP e SMB;
- **DVWA (Damn Vulnerable Web Application)** — aplicação web intencionalmente vulnerável, usada como alvo do ataque ao formulário de login.

---

## 🔍 Metodologia

### 1. Reconhecimento (Nmap)

Antes de qualquer ataque, mapeamos os serviços expostos no alvo:

```bash
nmap -sV -p- 192.168.56.102
```

Saída esperada (resumo): portas abertas como `21/tcp (ftp)`, `139,445/tcp (netbios-ssn/microsoft-ds)`, `80/tcp (http)`, entre outras do Metasploitable2.

> 📌 Resultado real do seu scan: *(cole aqui a saída do `nmap` e/ou um screenshot em `/images`)*

---

### 2. Cenário 1 — Força bruta em FTP

O Metasploitable2 expõe um servidor FTP (vsftpd) com credenciais fracas conhecidas, ideal para o primeiro teste.

```bash
# Ataque com usuário fixo e wordlist de senhas
medusa -h 192.168.56.102 -u msfadmin -P wordlists/passwords.txt -M ftp

# Ataque combinando lista de usuários e lista de senhas
medusa -h 192.168.56.102 -U wordlists/usernames.txt -P wordlists/passwords.txt -M ftp -t 4
```

Parâmetros:
- `-h` → host alvo
- `-u` / `-U` → usuário único / arquivo de usuários
- `-P` → arquivo de senhas (wordlist)
- `-M` → módulo (protocolo) a ser usado
- `-t` → número de threads paralelas (atenção: valores muito altos podem travar serviços vulneráveis)

> 📌 Evidência: *(screenshot do terminal mostrando `ACCOUNT FOUND` em `/images/ftp-bruteforce.png`)*

Script pronto: [`scripts/ftp_bruteforce.sh`](scripts/ftp_bruteforce.sh)

---

### 3. Cenário 2 — Automação de formulário web (DVWA)

Aqui o alvo passa a ser a camada de aplicação: o formulário de login do DVWA, acessado via requisição HTTP POST.

Antes de atacar, é preciso conhecer:
- o caminho do formulário (`/login.php` ou `/vulnerabilities/brute/`, dependendo do módulo do DVWA);
- os nomes dos campos do formulário (`username`, `password`, `Login`);
- a mensagem exibida em caso de falha (usada pelo Medusa para diferenciar sucesso de erro);
- o(s) cookie(s) de sessão/segurança necessários (o DVWA usa um cookie `security=low` e, em algumas versões, um token anti-CSRF — se houver token, é necessário extraí-lo antes, por exemplo com um pequeno script `curl` + `grep`, pois o Medusa não resolve CSRF sozinho).

```bash
medusa -h 192.168.56.102 \
  -u admin \
  -P wordlists/passwords.txt \
  -M web-form \
  -m FORM:"/dvwa/login.php:username=^USER^&password=^PASS^&Login=Login:F=Login failed" \
  -m COOKIE:"security=low; PHPSESSID=<substitua_pelo_valor_da_sua_sessao>"
```

Observações importantes:
- `F=Login failed` é o texto usado pelo Medusa para identificar uma tentativa **falha**; ajuste conforme a mensagem real exibida pela sua instância do DVWA;
- se o DVWA exigir `user_token` (anti-CSRF), automatize a captura desse token em um script auxiliar antes de cada tentativa (ou use o nível **Low** do módulo "Brute Force" do próprio DVWA, que foi feito justamente para este tipo de exercício, sem token);
- este cenário evidencia uma falha comum: **ausência de rate limiting / CAPTCHA / bloqueio de conta** após várias tentativas falhas.

> 📌 Evidência: *(screenshot da tentativa bem-sucedida em `/images/dvwa-bruteforce.png`)*

Script pronto: [`scripts/dvwa_bruteforce.sh`](scripts/dvwa_bruteforce.sh)

---

### 4. Cenário 3 — Password spraying em SMB com enumeração de usuários

Diferente da força bruta tradicional (muitas senhas para um usuário), o **password spraying** testa **poucas senhas muito comuns contra muitos usuários**, reduzindo o risco de bloqueio de conta por tentativas excessivas.

**Passo 1 — Enumeração de usuários via SMB:**

```bash
enum4linux -U 192.168.56.102
# alternativa:
rpcclient -U "" -N 192.168.56.102 -c "enumdomusers"
```

Isso retorna os nomes de usuários válidos no sistema (ex.: `msfadmin`, `user`, `service`, `postgres`), que alimentam a wordlist de usuários.

**Passo 2 — Password spraying com Medusa:**

```bash
medusa -h 192.168.56.102 -U wordlists/usernames.txt -p '123456' -M smbnt
```

Ou testando uma pequena lista de senhas comuns, uma por vez, contra todos os usuários:

```bash
for senha in 123456 password msfadmin; do
  medusa -h 192.168.56.102 -U wordlists/usernames.txt -p "$senha" -M smbnt
done
```

> 📌 Evidência: *(screenshot da enumeração de usuários e do spraying em `/images/smb-spraying.png`)*

Script pronto: [`scripts/smb_bruteforce.sh`](scripts/smb_bruteforce.sh)

---

## 📁 Wordlists

Wordlists simples, criadas propositalmente pequenas para fins didáticos (ambiente de laboratório, não uma auditoria real):

- [`wordlists/usernames.txt`](wordlists/usernames.txt) — usuários comuns/padrão do Metasploitable2 e de sistemas mal configurados em geral;
- [`wordlists/passwords.txt`](wordlists/passwords.txt) — senhas fracas/previsíveis, incluindo a credencial padrão do próprio Metasploitable2 (`msfadmin`).

Em um cenário real de auditoria, listas maiores (ex.: `rockyou.txt`, disponível no Kali em `/usr/share/wordlists/`) seriam utilizadas, sempre com autorização formal (contrato de pentest / termo de autorização).

---

## 📊 Resultados e evidências

| Cenário | Serviço | Credencial testada com sucesso | Tempo/tentativas | Screenshot |
|---|---|---|---|---|
| 1 | FTP | *(preencher após execução)* | *(preencher)* | `images/ftp-bruteforce.png` |
| 2 | DVWA (HTTP) | *(preencher após execução)* | *(preencher)* | `images/dvwa-bruteforce.png` |
| 3 | SMB | *(preencher após execução)* | *(preencher)* | `images/smb-spraying.png` |

> Preencha esta tabela e adicione os prints reais na pasta `/images` depois de executar os cenários no seu próprio laboratório.

---

## 🛡️ Recomendações de mitigação

Para cada cenário, as principais medidas de defesa:

**Geral (todos os serviços):**
- Política de senhas fortes (tamanho mínimo, complexidade, sem reutilização);
- Autenticação multifator (MFA) sempre que possível;
- Bloqueio temporário de conta após N tentativas falhas (*account lockout*);
- Monitoramento e alertas de tentativas de login repetidas (SIEM / fail2ban / logs centralizados);
- Desabilitar contas e serviços padrão não utilizados.

**FTP:**
- Substituir FTP por **SFTP/FTPS** (tráfego e credenciais em texto claro no FTP tradicional);
- Restringir acesso por IP/firewall;
- Desabilitar login anônimo e contas padrão.

**Aplicação Web (DVWA):**
- Implementar **rate limiting** e **CAPTCHA** após tentativas falhas;
- Bloqueio progressivo de conta/IP;
- Mensagens de erro genéricas (não revelar se o usuário existe ou não);
- Tokens anti-CSRF e proteção contra automação (ex.: detecção de user-agent/comportamento de bot);
- MFA no login.

**SMB:**
- Desabilitar enumeração anônima de usuários (RestrictAnonymous no Windows / configurações equivalentes no Samba);
- Política de bloqueio de conta específica para spraying (atenção a janelas de tempo, já que o spraying é desenhado para burlar lockouts tradicionais);
- Segmentação de rede e firewall para limitar exposição do SMB;
- Monitoramento de autenticações SMB malsucedidas em múltiplas contas (assinatura típica de spraying).

---

## ⚖️ Considerações éticas e legais

Testes de força bruta e password spraying só devem ser realizados:
- em ambientes **próprios** ou com **autorização formal e por escrito** (contrato/termo de pentest);
- dentro do **escopo** definido com o cliente/responsável pelo ambiente;
- com **registro** de todas as ações realizadas (logging), para fins de auditoria e responsabilização.

Realizar esses mesmos ataques contra sistemas de terceiros sem autorização é crime no Brasil e na maioria dos países.

---

## 📚 Aprendizados

- Senhas fracas e previsíveis continuam sendo uma das portas de entrada mais exploradas em ambientes reais;
- A ausência de *rate limiting*/bloqueio de conta transforma qualquer serviço autenticado em alvo viável de força bruta;
- *Password spraying* é especialmente perigoso porque evita gatilhos de bloqueio tradicionais baseados em "muitas tentativas por usuário";
- Ferramentas como Medusa tornam o processo de auditoria rápido, reforçando a importância de medidas defensivas em camadas (defesa em profundidade), e não apenas de senhas fortes isoladamente;
- Documentar o processo técnico (comandos, evidências, mitigação) é tão importante quanto executar o ataque — é isso que transforma um teste em um relatório de segurança útil.

---

## 🔗 Referências

- [Medusa — Documentação oficial](http://www.foofus.net/jmk/medusa/medusa.html)
- [Kali Linux — Site oficial](https://www.kali.org/)
- [DVWA — Damn Vulnerable Web Application](http://www.dvwa.co.uk/)
- [Nmap — Manual oficial](https://nmap.org/book/)
- [Metasploitable2 — Documentação (Rapid7)](https://docs.rapid7.com/metasploit/metasploitable-2/)
- Bootcamp de Segurança da Informação — [DIO](https://www.dio.me/)

---

## 📂 Estrutura do repositório

```
dio-medusa-bruteforce/
├── README.md
├── wordlists/
│   ├── usernames.txt
│   └── passwords.txt
├── scripts/
│   ├── ftp_bruteforce.sh
│   ├── dvwa_bruteforce.sh
│   └── smb_bruteforce.sh
└── images/
    └── (screenshots das execuções reais)
```

---

## 👤 Autor

Projeto desenvolvido como parte do desafio de projeto do Bootcamp de Segurança da Informação da [DIO](https://www.dio.me/).
