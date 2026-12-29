sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    digest="$(sha256sum "$1" | cut -d ' ' -f 1)"
  elif command -v shasum >/dev/null 2>&1; then
    digest="$(shasum -a 256 "$1" | cut -d ' ' -f 1)"
  else
    echo "no sha256sum or shasum on PATH" >&2
    return 1
  fi
  [ -n "$digest" ] || return 1
  echo "$digest"
}
