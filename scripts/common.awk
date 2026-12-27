# Shared by measure.awk and busy.awk.

# A line of ps: PID, five fields of the start time, CPU time, path with spaces.
# Sets pid, key (PID and start time), used (CPU seconds) and name.
function parse(line, f) {
  split(line, f, " ")
  pid = f[1]
  key = f[1] "_" f[3] "_" f[4] "_" f[5] "_" f[6]
  used = seconds(f[7])
  name = line
  sub(/^ *([^ ]+ +)([^ ]+ +)([^ ]+ +)([^ ]+ +)([^ ]+ +)([^ ]+ +)([^ ]+ +)/, "", name)
  sub(/^.*\//, "", name)
  gsub(/[[:cntrl:]]/, "", name)
}

# [days-][hours:]minutes:seconds
function seconds(text, part, n, i, total, days) {
  days = 0
  if (split(text, part, "-") == 2) {
    days = part[1]
    text = part[2]
  }
  n = split(text, part, ":")
  for (i = 1; i <= n; i++) total = total * 60 + part[i]
  return total + days * 86400
}

function duration(s) {
  if (s < 90) return "1 minute"
  if (s >= 172800) return int(s / 86400 + 0.5) " days"
  return (s < 7200) ? (int(s / 60 + 0.5) " minutes") : (int(s / 3600 + 0.5) " hours")
}
