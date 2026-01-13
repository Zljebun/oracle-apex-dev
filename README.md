# Oracle APEX Development Environment

Cloud development environment sa Oracle XE 21c i Oracle APEX 24.2 na GitHub Codespaces.

## 🚀 Brzi Start (15 minuta)

### Korak 1: Kreiraj Codespace
1. Klikni **Code** → **Codespaces** → **Create codespace on main**
2. Čekaj ~10 minuta dok se Oracle XE pokrene

### Korak 2: Preuzmi APEX
1. Idi na: https://www.oracle.com/tools/downloads/apex-downloads/
2. Prijavi se sa Oracle account-om (besplatan)
3. Preuzmi **Oracle APEX 24.2**

### Korak 3: Upload i Instaliraj
1. U Codespace-u, upload-uj ZIP u folder `apex-install/`
2. U terminalu pokreni:
```bash
bash .devcontainer/install-apex-full.sh
```
3. Čekaj ~15 minuta

### Korak 4: Otvori APEX
1. Klikni na **PORTS** tab (dolje)
2. Nađi port **8080**
3. Klikni **globe icon** da otvoriš u browseru

---

## 📋 Login Podaci

### APEX Development
| Polje | Vrijednost |
|-------|------------|
| URL | http://localhost:8080/ords/apex |
| Workspace | `TEST_WS` |
| Username | `DEV` |
| Password | `dev123` |

### APEX Administration
| Polje | Vrijednost |
|-------|------------|
| URL | http://localhost:8080/ords/apex_admin |
| Workspace | `INTERNAL` |
| Username | `ADMIN` |
| Password | `ApexAdmin123!` |

### Oracle Database
| Polje | Vrijednost |
|-------|------------|
| Host | localhost |
| Port | 1521 |
| SID | XE |
| PDB | XEPDB1 |
| SYS Password | ApexDev123! |

---

## 📁 Struktura Projekta

```
oracle-apex-dev/
├── .devcontainer/
│   ├── devcontainer.json      # Codespace konfiguracija
│   ├── setup-oracle.sh        # Oracle startup skripta
│   └── install-apex-full.sh   # APEX automatska instalacija
├── apex-install/              # APEX ZIP upload folder
├── src/
│   └── applications/          # APEX application exports
└── README.md
```

---

## 🛠 Korisne Komande

```bash
# Status kontejnera
docker ps

# Oracle logovi
docker logs oracle-xe-21c --tail 50

# ORDS logovi
docker logs ords-apex --tail 50

# Restart Oracle
docker restart oracle-xe-21c

# Restart ORDS
docker restart ords-apex

# SQL*Plus pristup
docker exec -it oracle-xe-21c sqlplus sys/ApexDev123!@localhost:1521/XEPDB1 as sysdba
```

---

## 🔧 Troubleshooting

### Oracle se ne pokreće
```bash
docker logs oracle-xe-21c
```

### APEX ne radi (HTTP 570)
Korisnici su zaključani. Pokreni:
```bash
docker exec oracle-xe-21c sqlplus -s sys/ApexDev123!@localhost:1521/XEPDB1 as sysdba <<EOF
ALTER USER APEX_PUBLIC_USER ACCOUNT UNLOCK;
EOF
```

### Port 8080 nije dostupan
U PORTS tabu, desni klik na 8080 → "Port Visibility" → "Public"

---

## 📦 Šta je uključeno

- **Oracle XE 21c** - Express Edition baza podataka
- **Oracle APEX 24.2** - Low-code development platform
- **ORDS 25.4** - Oracle REST Data Services
- **Claude Code CLI** - AI asistent za razvoj
- **VS Code Extensions** - Oracle Developer Tools

---

## 🔄 Za novi projekat

Ovaj repozitorijum možeš koristiti kao template:
1. Settings → Check "Template repository"
2. Za novi projekat: "Use this template"

Ili jednostavno kloniraj i kreiraj novi Codespace.

---

## 📝 Test Aplikacija

Automatski se kreira:
- **Aplikacija ID**: 1000
- **Ime**: Employees App
- **Stranica**: Interactive Report sa EMPLOYEES tabelom
- **Podaci**: 5 test zapisa

---

Kreirano: Januar 2026.
