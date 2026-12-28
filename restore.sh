#!/usr/bin/env bash
# Проверка контрольной суммы и восстановление проекта из зашифрованного git bundle.
# Использование: ./restore.sh [ПУТЬ_НАЗНАЧЕНИЯ]

set -euo pipefail

# Каталог, в котором лежит архив и этот скрипт.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARCHIVE="${SCRIPT_DIR}/project_git.bundle.gpg"
SUM_FILE="${ARCHIVE}.sha256"
DEST_DIR="${1:-./project_restored}"
TMP_BUNDLE=""

# Удаляет временный расшифрованный bundle при любом завершении.
cleanup() {
    if [[ -n "${TMP_BUNDLE}" && -f "${TMP_BUNDLE}" ]]; then
        shred -u "${TMP_BUNDLE}" 2>/dev/null || rm -f "${TMP_BUNDLE}"
    fi
}
trap cleanup EXIT

if [[ ! -f "${ARCHIVE}" ]]; then
    echo "Ошибка: не найден файл ${ARCHIVE}" >&2
    exit 1
fi

if [[ -e "${DEST_DIR}" ]]; then
    echo "Ошибка: каталог назначения уже существует: ${DEST_DIR}" >&2
    exit 1
fi

if [[ -f "${SUM_FILE}" ]]; then
    echo "[1/3] Проверка SHA-256..."
    (cd "${SCRIPT_DIR}" && sha256sum -c "$(basename "${SUM_FILE}")")
fi

TMP_BUNDLE="$(mktemp "${TMPDIR:-/tmp}/.restore_bundle_XXXXXX.bundle")"
chmod 600 "${TMP_BUNDLE}"

echo "[2/3] Расшифровка архива (введи пароль)..."
gpg --yes --decrypt --no-symkey-cache --output "${TMP_BUNDLE}" "${ARCHIVE}"

echo "[3/3] Проверка целостности и клонирование в ${DEST_DIR}..."
git bundle verify "${TMP_BUNDLE}"
git clone "${TMP_BUNDLE}" "${DEST_DIR}"
git -C "${DEST_DIR}" remote remove origin

echo "Готово! Проект восстановлен в: ${DEST_DIR}"
