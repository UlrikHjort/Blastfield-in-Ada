# Blastfield

Blastfield is ASCII clone of the classic mine finding game, written in Ada.

## Rules

- Reveal cells without stepping on a hidden mine.
- Numbers show how many neighbor cells contain mines.
- Flags mark cells you think are dangerous.
- The first reveal is always safe.

## Commands

- `r ROW COL` reveal a cell
- `f ROW COL` add or remove a flag
- `n` start a new game
- `h` show help
- `q` quit

## Build

With `gprbuild`:

```text
make
```

With `gnatmake`:

```text
make GNAT_BUILDER=gnatmake
```

## Run

```text
./blastfield
```

## Clean

```text
make clean
```
