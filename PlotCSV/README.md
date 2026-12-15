# PlotCSV

Copy [PlotCSV.HC](./PlotCSV.HC) and [Example.CSV](./Example.CSV) to your
guest home directory, then run these commands.

```c
ExeFile("~/PlotCSV.HC");
PlotCSV("~/Example.CSV");
```

The chart appears in the terminal's DolDoc document with the sample count,
minimum, and maximum. Samples are spaced evenly in file order.

Use one unquoted decimal number per line, with no header. Blank lines are
ignored. Signed values, fractions, scientific notation, LF, and CRLF are
accepted. Use up to 512 samples, 18 digits before the exponent, and an
exponent between −100 and 100. Keep the file at or below 64 KiB.
