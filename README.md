# pico2-blink

![Rust](https://img.shields.io/badge/language-Rust-orange?logo=rust)
![Target](https://img.shields.io/badge/target-RP2350%20%28Pico%202%29-blue)
![License](https://img.shields.io/badge/license-MIT-green)

Blikání vestavěnou LED na **Raspberry Pi Pico 2 (RP2350)** napsané v Rustu s [Embassy](https://embassy.dev) async frameworkem.

Slouží zároveň jako **šablona** pro další Pico 2 projekty – `memory.x`, `build.rs` a `.cargo/config.toml` jsou předpřipraveny a funkční.

## Požadavky

- Rust toolchain s `thumbv8m.main-none-eabihf` targetem:
  ```powershell
  rustup target add thumbv8m.main-none-eabihf
  ```
- **picotool** – stáhni z [github.com/raspberrypi/picotool/releases](https://github.com/raspberrypi/picotool/releases)
  a umísti `picotool.exe` (+ jeho soubory) do `.cargo/picotool/`
  (tato složka je v `.gitignore` – binárky se necommitují)

## Build a nahrání

1. Připoj Pico 2 v BOOTSEL módu (drž tlačítko BOOTSEL → připoj USB → pusť)
2. Spusť:
   ```powershell
   cargo run --release
   ```

## Struktura projektu

```
Cargo.toml        závislosti a embassy features
memory.x          paměťová mapa RP2350 + umístění IMAGE_DEF
build.rs          přidá memory.x do linker search path
src/main.rs       hlavní kód – blikání PIN_25 co 500 ms
.cargo/
  config.toml     target, linker flagy, runner (flash.bat)
  picotool/       ← sem vlož picotool.exe (není v gitu, viz .gitignore)
flash.bat         převede ELF → UF2 a nahraje přes picotool
LICENSE           MIT
```

---

## Kde psát kód

Veškerý kód píšeš do **`src/main.rs`** – to je jediný soubor, který běžně měníš.

Pokud chceš projekt rozdělit do více souborů (modul pro senzor, displej apod.):
```
src/
  main.rs        ← vstupní bod
  sensor.rs      ← vlastní modul
  display.rs     ← vlastní modul
```
V `main.rs` pak stačí:
```rust
mod sensor;
mod display;
```

Nové závislosti nebo features přidáváš do **`Cargo.toml`**.  
Soubory `memory.x`, `build.rs` a `.cargo/` **nemaž a neměň** – jsou součástí šablony.

Po každé změně kódu:
```powershell
cargo run --release   # build + nahrání (Pico 2 musí být v BOOTSEL módu)
```

---

## Záludnosti RP2350 – přečti než budeš ladit pád do BOOTSEL

### 1. `memory.x` – žádný boot2 offset

RP2350 (Pico 2) nepotřebuje tzv. *second-stage bootloader* (`boot2`).  
Jeho boot ROM načítá firmware přímo z adresy `0x10000000`.

**RP2040** měl v prvních 256 B flash `boot2`, proto bylo správné:
```
FLASH : ORIGIN = 0x10000100   ← SPRÁVNĚ pro RP2040
```

Na **RP2350** způsobí `ORIGIN = 0x10000100` okamžitý pád do BOOTSEL, protože
vektorová tabulka bude umístěna na špatnou adresu. Správně:
```
FLASH : ORIGIN = 0x10000000   ← SPRÁVNĚ pro RP2350
```

### 2. IMAGE_DEF – povinný blok pro boot ROM RP2350

Boot ROM RP2350 prohledá prvních **4 KB flash** a hledá magic bloky
`0xffffded3` / `0xab123579` (IMAGE_DEF). Pokud je nenajde → pád do BOOTSEL.

Embassy-rp automaticky vygeneruje IMAGE_DEF a umístí ho do sekce `.start_block`
(při `features = ["rp235xa"]`). Jenže `cortex-m-rt` linker skript o sekci
`.start_block` neví, takže ji bez explicitního pokynu umístí za 4 KB hranici.

Oprava v `memory.x`:
```
# 1) posunout _stext (začátek .text) za IMAGE_DEF
_stext = ORIGIN(FLASH) + 0x130;

# 2) vložit sekci hned za vektorovou tabulku
SECTIONS {
  .start_block : {
    KEEP(*(.start_block));
  } > FLASH
} INSERT AFTER .vector_table;
```

Adresa `0x130` je zvolena takto:
- vektorová tabulka RP2350 = 276 B = `0x114`
- `Block<1>` (IMAGE_DEF) = 20 B = `0x14`
- → zarovnání na nejbližší `0x10`-bajtovou hranici = `0x130`

### 3. `build.rs` – linker musí najít `memory.x`

`cortex-m-rt` hledá `memory.x` v linker search path. Bez `build.rs` přidávajícího
kořen projektu do search path může linkování selhat v závislosti na prostředí.

```rust
fn main() {
    println!("cargo:rustc-link-search={}", std::env::var("CARGO_MANIFEST_DIR").unwrap());
    println!("cargo:rerun-if-changed=memory.x");
}
```

### Ověření pomocí picotool

Před nahráním lze ověřit, že IMAGE_DEF je v binárce na správné adrese:
```powershell
.cargo\picotool\picotool.exe info -a -t elf .\target\thumbv8m.main-none-eabihf\release\pico2-blink
```

Správný výstup:
```
Metadata Block 1
 address:             0x10000114   ← musí být < 0x11000 (první 4 KB)
 image type:          ARM Secure
 target chip:         RP2350
```
