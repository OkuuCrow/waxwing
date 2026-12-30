//! Works out when the sun rises and sets, without using the internet.

/// Hours after midnight UTC for sunrise and sunset. None near the poles,
/// when the sun stays up or down all day.
/// The formula is the short one from the Almanac for Computers (1990).
pub fn rise_and_set(day_of_year: u32, latitude: f64, longitude: f64) -> Option<(f64, f64)> {
    let one = |rising: bool| -> Option<f64> {
        let long_hour = longitude / 15.0;
        let time = day_of_year as f64 + ((if rising { 6.0 } else { 18.0 }) - long_hour) / 24.0;
        let anomaly = 0.9856 * time - 3.289;
        let sun = (anomaly + 1.916 * anomaly.to_radians().sin() + 0.020 * (2.0 * anomaly).to_radians().sin() + 282.634).rem_euclid(360.0);
        let mut right = (0.91764 * sun.to_radians().tan()).atan().to_degrees().rem_euclid(360.0);
        // Put it in the same quarter of the circle as the sun.
        right += (sun / 90.0).floor() * 90.0 - (right / 90.0).floor() * 90.0;
        let sin_dec = 0.39782 * sun.to_radians().sin();
        let cos_dec = sin_dec.asin().cos();
        let angle = (90.833_f64.to_radians().cos() - sin_dec * latitude.to_radians().sin()) / (cos_dec * latitude.to_radians().cos());
        if !(-1.0..=1.0).contains(&angle) {
            return None;
        }
        let turn = if rising { 360.0 - angle.acos().to_degrees() } else { angle.acos().to_degrees() };
        let hour = turn / 15.0;
        Some((hour + right / 15.0 - 0.06571 * time - 6.622 - long_hour).rem_euclid(24.0))
    };
    Some((one(true)?, one(false)?))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn matches_known_times() {
        // London on 21 June: about 03:43 and 20:21 UTC.
        let (rise, set) = rise_and_set(172, 51.5, -0.13).unwrap();
        assert!((rise - 3.72).abs() < 0.1 && (set - 20.36).abs() < 0.1, "{rise} {set}");
        // New York on 21 December: about 12:17 and 21:32 UTC.
        let (rise, set) = rise_and_set(355, 40.7, -74.0).unwrap();
        assert!((rise - 12.28).abs() < 0.1 && (set - 21.53).abs() < 0.1, "{rise} {set}");
        assert!(rise_and_set(172, 80.0, 0.0).is_none());
    }
}
