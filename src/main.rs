#![no_std]
#![no_main]

use defmt::*;
use embassy_executor::Spawner;
use embassy_rp::gpio;
use embassy_time::{Duration, Timer};
use gpio::{Level, Output};
use {defmt_rtt as _, panic_probe as _};

#[embassy_executor::main]
async fn main(_spawner: Spawner) {
    // Inicializace periferií RP2350 s výchozím nastavením hodin
    let peripherals = embassy_rp::init(Default::default());
    info!("Pico 2 úspěšně inicializováno!");

    // Konfigurace pinu 25 (integrovaná LED na Pico 2) jako výstupní
    let mut led = Output::new(peripherals.PIN_25, Level::Low);

    loop {
        info!("LED zapnuta");
        led.set_high();
        Timer::after(Duration::from_millis(500)).await;

        info!("LED vypnuta");
        led.set_low();
        Timer::after(Duration::from_millis(500)).await;
    }
}