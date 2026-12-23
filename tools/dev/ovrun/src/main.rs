use optivorbis::{OggToOgg, Remuxer, VorbisOptimizerSettings, remuxer::ogg_to_ogg};
use std::{env, fs, io::Cursor};
fn main() {
    let a: Vec<String> = env::args().collect();
    let data = fs::read(&a[1]).unwrap();
    let mut out = Vec::new();
    let mut m = ogg_to_ogg::Settings::default();
    m.randomize_stream_serials = false;
    OggToOgg::new(m, VorbisOptimizerSettings::default()).remux(Cursor::new(&data), &mut out).unwrap();
    fs::write(&a[2], &out).unwrap();
    println!("{} {}", data.len(), out.len());
}
