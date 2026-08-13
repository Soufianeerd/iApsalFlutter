#!/usr/bin/env bash
#
# iApsal — validation de livraison.
#
# Trois phases, délibérément séparées :
#
#   1. CORE VALIDATION   analyse statique et tests. Bloquant.
#   2. PLATFORM BUILDS   compilations. Non bloquant : une cible absente de la
#                        machine ne doit pas faire échouer la validation.
#   3. EXTERNAL SIGNING  contrôles de publication. Informatif.
#
# La phase 1 échoue franchement. Les phases 2 et 3 rapportent sans interrompre :
# ne pas disposer de Xcode n'est pas un défaut du code.
#
# Usage :
#   ./scripts/final_validation.sh              tout
#   ./scripts/final_validation.sh --core       phase 1 seule
#   ./scripts/final_validation.sh --no-builds  phases 1 et 3

set -u
set -o pipefail

RACINE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$RACINE"

JOURNAL="$RACINE/validation-$(date +%Y%m%d-%H%M%S).log"
ECHECS_CORE=0
BUILDS_OK=()
BUILDS_KO=()

if [ -t 1 ]; then
  G=$'\033[32m'; R=$'\033[31m'; J=$'\033[33m'; B=$'\033[1m'; Z=$'\033[0m'
else
  G=''; R=''; J=''; B=''; Z=''
fi

titre() { printf '\n%s══ %s ══%s\n' "$B" "$1" "$Z" | tee -a "$JOURNAL"; }
info()  { printf '   %s\n' "$1" | tee -a "$JOURNAL"; }
ok()    { printf '%s   OK%s   %s\n' "$G" "$Z" "$1" | tee -a "$JOURNAL"; }
ko()    { printf '%s   KO%s   %s\n' "$R" "$Z" "$1" | tee -a "$JOURNAL"; }
skip()  { printf '%s   --%s   %s\n' "$J" "$Z" "$1" | tee -a "$JOURNAL"; }

# Étape bloquante : un échec est comptabilisé et la validation finira en erreur.
etape_core() {
  local libelle="$1"; shift
  titre "$libelle"
  if "$@" 2>&1 | tee -a "$JOURNAL"; then
    ok "$libelle"
  else
    ko "$libelle"
    ECHECS_CORE=$((ECHECS_CORE + 1))
  fi
}

# Étape non bloquante.
etape_build() {
  local libelle="$1"; shift
  titre "$libelle"
  if "$@" 2>&1 | tee -a "$JOURNAL"; then
    ok "$libelle"; BUILDS_OK+=("$libelle")
  else
    ko "$libelle"; BUILDS_KO+=("$libelle")
  fi
}

CORE=1; BUILDS=1; SIGNING=1
case "${1:-}" in
  --core)      BUILDS=0; SIGNING=0 ;;
  --no-builds) BUILDS=0 ;;
  '')          ;;
  *) echo "Option inconnue : $1"; exit 2 ;;
esac

printf '%siApsal — validation de livraison%s\n' "$B" "$Z" | tee "$JOURNAL"
info "Racine   : $RACINE"
info "Journal  : $JOURNAL"
info "Date     : $(date '+%d/%m/%Y %H:%M:%S')"

if ! command -v flutter >/dev/null 2>&1; then
  ko "Flutter est introuvable dans le PATH. Validation impossible."
  exit 1
fi

# ─────────────────────────────────────────────────────────────────────
#  PHASE 1 — CORE VALIDATION (bloquante)
# ─────────────────────────────────────────────────────────────────────
if [ "$CORE" = 1 ]; then
  titre "PHASE 1 — CORE VALIDATION"

  flutter --version 2>&1 | tee -a "$JOURNAL"
  dart --version     2>&1 | tee -a "$JOURNAL"
  flutter doctor -v  2>&1 | tee -a "$JOURNAL"

  etape_core "Dépendances"        flutter pub get
  etape_core "Formatage"          dart format --set-exit-if-changed .
  etape_core "Analyse statique"   flutter analyze
  etape_core "Tests"              flutter test
  etape_core "Tests + couverture" flutter test --coverage

  # Informatif : des dépendances en retard ne bloquent pas une livraison.
  titre "Dépendances en retard (informatif)"
  flutter pub outdated 2>&1 | tee -a "$JOURNAL" || true

  # Le nombre de tests est extrait du journal, jamais saisi à la main :
  # aucun document ne doit annoncer un chiffre qui n'a pas été mesuré.
  titre "Décompte des tests"
  NB=$(grep -oE '\+[0-9]+' "$JOURNAL" | tail -1 | tr -d '+' || true)
  if [ -n "${NB:-}" ]; then
    info "Tests passés : $NB"
    info "Reporter ce nombre dans FINAL_PROJECT_STATUS.md et dans le handoff."
  else
    skip "Décompte introuvable — relire le journal."
  fi
fi

# ─────────────────────────────────────────────────────────────────────
#  PHASE 2 — PLATFORM BUILDS (non bloquante)
# ─────────────────────────────────────────────────────────────────────
if [ "$BUILDS" = 1 ]; then
  titre "PHASE 2 — PLATFORM BUILDS"
  info "Une cible indisponible sur cette machine n'est pas un défaut du code."

  etape_build "Android — App Bundle" flutter build appbundle --release
  etape_build "Android — APK"        flutter build apk --release
  etape_build "Web"                  flutter build web --release

  if [ "$(uname -s)" = "Darwin" ]; then
    etape_build "macOS" flutter build macos --release

    # iOS n'est tenté que si la chaîne est réellement présente. Lancer la
    # commande sans Xcode complet produit une erreur qui ne dit rien sur le
    # projet.
    if command -v xcodebuild >/dev/null 2>&1 && command -v pod >/dev/null 2>&1; then
      etape_build "iOS — IPA" flutter build ipa --release
    else
      skip "iOS — Xcode complet ou CocoaPods absent (voir la phase 3)"
    fi
  else
    skip "macOS et iOS — machine non Apple"
  fi
else
  titre "PHASE 2 — PLATFORM BUILDS"
  skip "ignorée à la demande"
fi

# ─────────────────────────────────────────────────────────────────────
#  PHASE 3 — EXTERNAL SIGNING (informative)
# ─────────────────────────────────────────────────────────────────────
if [ "$SIGNING" = 1 ]; then
  titre "PHASE 3 — EXTERNAL SIGNING"
  info "Ces points relèvent de décisions d'entreprise, pas du code."

  if grep -rq 'com\.example' android/app/build.gradle* ios/ macos/ 2>/dev/null; then
    ko "Identifiant d'application encore en « com.example » — refusé par Apple et Google"
  else
    ok "Aucun « com.example » résiduel"
  fi

  if grep -q 'signingConfigs.getByName("debug")' android/app/build.gradle* 2>/dev/null; then
    ko "Android signé avec les clés de debug — refusé par Google Play"
  else
    ok "Configuration de signature Android personnalisée"
  fi

  if [ -f android/key.properties ]; then
    info "android/key.properties présent."
    if git check-ignore -q android/key.properties 2>/dev/null; then
      ok "android/key.properties est bien ignoré par Git"
    else
      ko "android/key.properties N'EST PAS ignoré par Git — risque de fuite de clé"
    fi
  else
    skip "android/key.properties absent — keystore de production à fournir"
  fi

  titre "Recherche de secrets versionnés"
  MOTIF='BEGIN [A-Z ]*PRIVATE KEY|apiKey|api_key|password *=|secret *=|token *='
  if git ls-files -z 2>/dev/null \
       | xargs -0 grep -lEI "$MOTIF" 2>/dev/null \
       | grep -v -e '^docs/' -e '^scripts/' -e '\.lock$' > /tmp/iapsal_secrets.$$; then
    if [ -s /tmp/iapsal_secrets.$$ ]; then
      ko "Fichiers à vérifier :"
      cat /tmp/iapsal_secrets.$$ | tee -a "$JOURNAL"
    else
      ok "Aucun secret évident dans les fichiers suivis"
    fi
  else
    ok "Aucun secret évident dans les fichiers suivis"
  fi
  rm -f /tmp/iapsal_secrets.$$

  for e in '*.keystore' '*.jks' '*.p12' '*.mobileprovision' '.env'; do
    if git ls-files "$e" 2>/dev/null | grep -q .; then
      ko "Fichier sensible versionné : $e"
    fi
  done
fi

# ─────────────────────────────────────────────────────────────────────
#  SYNTHÈSE
# ─────────────────────────────────────────────────────────────────────
titre "SYNTHÈSE"
if [ ${#BUILDS_OK[@]} -gt 0 ]; then
  info "Compilations réussies : ${BUILDS_OK[*]}"
fi
if [ ${#BUILDS_KO[@]} -gt 0 ]; then
  info "Compilations en échec : ${BUILDS_KO[*]}"
fi
info "Journal complet : $JOURNAL"

if [ "$ECHECS_CORE" -eq 0 ]; then
  printf '\n%s CORE VALIDATION : succès %s\n\n' "$G$B" "$Z"
  exit 0
else
  printf '\n%s CORE VALIDATION : %d étape(s) en échec %s\n\n' "$R$B" "$ECHECS_CORE" "$Z"
  exit 1
fi
