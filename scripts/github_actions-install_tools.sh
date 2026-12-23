#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

function retry_command() {
  # Source: https://github.com/aws-quickstart/quickstart-linux-utilities/blob/master/quickstart-cfn-tools.source#L413-L433
  # $1 = NumberOfRetries $2 = Command
  # retry_command 10 some_command.sh
  # Command will retry with linear back-off
  local -r __tries="${1}"; shift
  declare -a __run=("${@}")
  local -i __backoff_delay=2
  local __current_try=0
  until "${__run[@]}"
    do
      if (( __current_try == __tries ))
      then
        echo "Tried ${__current_try} times and failed!"
        return 1
      else
        echo "Retrying ...."
        sleep $(((__backoff_delay++) + (__current_try++)))
      fi
    done
}

function get_arch() {
  case "$(uname -m)" in
    armv5*) echo -n "armv5";;
    armv6*) echo -n "armv6";;
    armv7*) echo -n "armv7";;
    aarch64) echo -n "arm64";;
    arm64) echo -n "arm64";;
    x86) echo -n "386";;
    x86_64) echo -n "amd64";;
    i686) echo -n "386";;
    i386) echo -n "386";;
  esac
}

KERNEL="$(uname | tr '[:upper:]' '[:lower:]')"
ARCH="$(get_arch)"

# A directory the runner's user can write to on Linux and macOS alike.
BIN_DIR="${HOME}/.local/bin"
mkdir -p "${BIN_DIR}"
if [[ -n "${GITHUB_PATH:-}" ]]; then
  echo "${BIN_DIR}" >> "${GITHUB_PATH}"
fi

# Pinned: looking up the latest release is an unauthenticated API call that gets rate limited.
TF_DOCS_VERSION='0.25.1'
echo "Install terraform-docs ${TF_DOCS_VERSION}"
mkdir tf-docs-download
TFDOCS_URL="https://github.com/terraform-docs/terraform-docs/releases/download/v${TF_DOCS_VERSION}/terraform-docs-v${TF_DOCS_VERSION}-${KERNEL}-${ARCH}.tar.gz"
wget -qO- "${TFDOCS_URL}" | tar -C tf-docs-download -xzf -
cp tf-docs-download/terraform-docs "${BIN_DIR}"

TFLINT_VERSION='0.63.1'
echo "Install tflint ${TFLINT_VERSION}"
TFLINT_URL="https://github.com/terraform-linters/tflint/releases/download/v${TFLINT_VERSION}/tflint_${KERNEL}_${ARCH}.zip"
curl -sL "${TFLINT_URL}" -o /tmp/tflint.zip
unzip -o -d "${BIN_DIR}" /tmp/tflint.zip
chmod +x "${BIN_DIR}/tflint"
rm -f /tmp/tflint.zip
