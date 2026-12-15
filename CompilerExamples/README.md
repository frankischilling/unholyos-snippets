# Compiler Examples

Copy the three HolyC files to your guest home directory. Run each file at
the prompt with `ExeFile()` and compare the printed lines below.

| File | What it demonstrates | Output |
| --- | --- | --- |
| [DefaultArgument.HC](./DefaultArgument.HC) | Calling the same function with its default argument and with an explicit argument | `Default scale 21` and `Explicit scale 14` |
| [FunctionPointer.HC](./FunctionPointer.HC) | Calling a function through a typed pointer | `Indirect result 36` |
| [FormattedOutput.HC](./FormattedOutput.HC) | A standalone formatted string statement with hex and decimal conversions | `Hex 2A decimal 42` |

```c
ExeFile("~/DefaultArgument.HC");
ExeFile("~/FunctionPointer.HC");
ExeFile("~/FormattedOutput.HC");
```
