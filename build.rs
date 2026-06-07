//! Build skript – přidá kořenový adresář projektu do linker search path,
//! aby cortex-m-rt mohl najít `memory.x`.

fn main() {
    // Řekni Cargo, kde hledat linker skripty (memory.x je v rootu projektu)
    println!("cargo:rustc-link-search={}", std::env::var("CARGO_MANIFEST_DIR").unwrap());

    // Znovu spusť build skript pouze pokud se memory.x změní
    println!("cargo:rerun-if-changed=memory.x");
}
