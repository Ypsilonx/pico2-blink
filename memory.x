MEMORY
{
  /* RP2350 (Pico 2): boot ROM načítá aplikaci přímo z 0x10000000, žádný boot2 offset */
  FLASH : ORIGIN = 0x10000000, LENGTH = 4096K
  RAM   : ORIGIN = 0x20000000, LENGTH = 520K
}

/*
 * Posuneme _stext (začátek .text) za IMAGE_DEF blok:
 *  - .vector_table RP2350:  276 B = 0x114  (69 vektorů × 4 B)
 *  - .start_block (IMAGE_DEF Block<1>): 20 B = 0x14
 *  - zarovnání na 0x130 = první 16-bajtová hranice za 0x128
 * Vše je stále v prvních 4 KB flash → boot ROM IMAGE_DEF najde.
 */
_stext = ORIGIN(FLASH) + 0x130;

SECTIONS {
  /*
   * IMAGE_DEF blok požadovaný boot ROM RP2350.
   * Embassy-rp jej vkládá do .start_block při feature "rp235xa".
   * INSERT AFTER umístí sekci hned za vektorovou tabulku.
   */
  .start_block : {
    KEEP(*(.start_block));
  } > FLASH
} INSERT AFTER .vector_table;