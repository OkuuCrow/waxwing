//! Reminds you to look away from the screen, and to stand up now and then.
//! Only time that you're really using the computer counts.

/// How long everything takes, in seconds. Standing up can be off (0).
#[derive(Clone, Copy)]
pub struct Plan {
    pub look_every: u64,
    pub look_for: u64,
    pub stand_every: u64,
    pub stand_for: u64,
}

#[derive(Default)]
pub struct Breaks {
    since_look: u64,
    since_stand: u64,
    away: u64,
    /// While a break is on, or waiting, nothing else is counted.
    waiting: bool,
}

impl Breaks {
    /// Call this every second. Answers when it's time for a break:
    /// (what kind, for how many seconds).
    pub fn tick(&mut self, plan: Plan, here: bool) -> Option<(&'static str, u64)> {
        if !here {
            // Being away for long enough is a break too.
            self.away += 1;
            if self.away >= plan.look_for {
                self.since_look = 0;
            }
            if self.away >= plan.stand_for {
                self.since_stand = 0;
            }
            return None;
        }
        self.away = 0;
        if self.waiting {
            return None;
        }
        self.since_look += 1;
        self.since_stand += 1;
        if plan.stand_every > 0 && self.since_stand >= plan.stand_every {
            self.waiting = true;
            return Some(("stand", plan.stand_for));
        }
        if self.since_look >= plan.look_every {
            self.waiting = true;
            return Some(("look", plan.look_for));
        }
        None
    }

    /// The break is over, or you skipped it.
    pub fn done(&mut self, kind: &str) {
        self.waiting = false;
        self.since_look = 0;
        if kind == "stand" {
            self.since_stand = 0;
        }
    }

    /// Asks again in this many seconds.
    pub fn later(&mut self, plan: Plan, seconds: u64) {
        self.waiting = false;
        self.since_look = plan.look_every.saturating_sub(seconds);
        if plan.stand_every > 0 {
            self.since_stand = self.since_stand.min(plan.stand_every.saturating_sub(seconds));
        }
    }

    pub fn forget(&mut self) {
        *self = Breaks::default();
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    const PLAN: Plan = Plan { look_every: 100, look_for: 10, stand_every: 250, stand_for: 60 };

    fn wait(breaks: &mut Breaks, seconds: u64) -> Option<(&'static str, u64)> {
        (0..seconds).find_map(|_| breaks.tick(PLAN, true))
    }

    #[test]
    fn looks_away_and_stands_up() {
        let mut breaks = Breaks::default();
        assert_eq!(wait(&mut breaks, 99), None);
        assert_eq!(wait(&mut breaks, 1), Some(("look", 10)));
        // It doesn't ask twice.
        assert_eq!(wait(&mut breaks, 500), None);
        breaks.done("look");
        assert_eq!(wait(&mut breaks, 100), Some(("look", 10)));
        breaks.done("look");
        assert_eq!(wait(&mut breaks, 50), Some(("stand", 60)));
        breaks.done("stand");
        assert_eq!(wait(&mut breaks, 99), None);
    }

    #[test]
    fn being_away_counts_as_a_break() {
        let mut breaks = Breaks::default();
        wait(&mut breaks, 90);
        for _ in 0..10 {
            breaks.tick(PLAN, false);
        }
        assert_eq!(wait(&mut breaks, 99), None);
        assert_eq!(wait(&mut breaks, 1), Some(("look", 10)));
    }

    #[test]
    fn later_asks_again() {
        let mut breaks = Breaks::default();
        wait(&mut breaks, 100);
        breaks.later(PLAN, 30);
        assert_eq!(wait(&mut breaks, 29), None);
        assert!(wait(&mut breaks, 1).is_some());
    }
}
