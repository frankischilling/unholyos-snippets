# ClearAlias

Copy [ClearAlias.HC](./ClearAlias.HC) to your guest home directory and run
`AdamFile("~/ClearAlias.HC");`. Then type `clear` at the HolyC prompt.
The alias invokes the native `DocClear;` command.

Run `ClearAliasOff;` to unload the input hook. Run
`Adam("ClearAliasOn;");` to enable it again. If multiple aliases are
loaded, turn them off in reverse load order. To load ClearAlias on startup,
add the `AdamFile()` call to your personal `Once.HC` or `Once.HC.Z`.
