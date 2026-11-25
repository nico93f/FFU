//! Just enough WAV writing to save an offline render: 16-bit stereo PCM.

use std::io::{self, Write};

pub fn write<W: Write>(mut out: W, sample_rate: u32, frames: &[[f32; 2]]) -> io::Result<()> {
    const CHANNELS: u16 = 2;
    const BYTES_PER_SAMPLE: u16 = 2;
    let too_long = || io::Error::new(io::ErrorKind::InvalidInput, "too long for a WAV file");
    let data_bytes = frames
        .len()
        .checked_mul(usize::from(CHANNELS * BYTES_PER_SAMPLE))
        .and_then(|bytes| u32::try_from(bytes).ok())
        .filter(|bytes| *bytes <= u32::MAX - 36)
        .ok_or_else(too_long)?;

    out.write_all(b"RIFF")?;
    out.write_all(&(36 + data_bytes).to_le_bytes())?;
    out.write_all(b"WAVEfmt ")?;
    out.write_all(&16_u32.to_le_bytes())?;
    out.write_all(&1_u16.to_le_bytes())?; // PCM
    out.write_all(&CHANNELS.to_le_bytes())?;
    out.write_all(&sample_rate.to_le_bytes())?;
    let byte_rate = sample_rate * u32::from(CHANNELS * BYTES_PER_SAMPLE);
    out.write_all(&byte_rate.to_le_bytes())?;
    out.write_all(&(CHANNELS * BYTES_PER_SAMPLE).to_le_bytes())?;
    out.write_all(&(BYTES_PER_SAMPLE * 8).to_le_bytes())?;
    out.write_all(b"data")?;
    out.write_all(&data_bytes.to_le_bytes())?;
    for frame in frames {
        for sample in frame {
            let value = (sample.clamp(-1.0, 1.0) * f32::from(i16::MAX)).round() as i16;
            out.write_all(&value.to_le_bytes())?;
        }
    }
    out.flush()
}
