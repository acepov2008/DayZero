Windows + Office activator. Portable.

1. Put this folder anywhere - USB stick, D:\Tools, a share. Drive letter
   and folder name don't matter.
2. Right-click ACTIVATE.cmd -> Run as administrator.
3. Read the result on screen. Log is in _work\activation-log.txt.

Safe to run again. Already-licensed parts are skipped.
Uses _work\ next to the script, or %TEMP%\MASPortable if that is
read-only or the folder is on a network share.

Options: --offline (no internet), --force (re-act even if licensed),
--fetch (allow download if MAS_AIO.cmd is missing).

Exit codes: 0 ok, 10 Windows failed, 20 Office failed, 30 both,
97 engine unreadable, 98 hash mismatch, 99 engine missing.