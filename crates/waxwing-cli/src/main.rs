//! The "waxwing" command. This file only works out what you asked for.
//! The other files do it.

mod calendar;
mod clipboard;
mod colours;
mod daily;
mod distro;
mod doctor;
mod extras;
mod plugins;
mod process;
mod report;
mod session;
mod talk;
mod values;

use clap::{CommandFactory, Parser, Subcommand, ValueEnum};
use serde_json::json;
use std::path::PathBuf;
use std::process::ExitCode;
use talk::{ask, say, tell, tell_shell, topic, Done};

#[derive(Parser)]
#[command(name = "waxwing", version, about = "Controls the Waxwing desktop", arg_required_else_help = true)]
struct Cli {
    /// Print data as JSON, for scripts
    #[arg(long, global = true)]
    json: bool,
    #[command(subcommand)]
    command: Commands,
}

#[derive(Subcommand)]
enum Commands {
    /// Start Waxwing, if it isn't running yet
    Start,
    /// Close the bar, panels and background service
    Stop,
    /// Stop and start again
    Restart,
    /// Show what's running
    Status,
    /// Show the version
    Version,
    /// Show one setting, or all of them
    Get { key: Option<String> },
    /// Change a setting
    Set {
        key: String,
        #[arg(allow_hyphen_values = true)]
        value: String,
    },
    /// Put a setting back to normal
    Reset { key: String },
    /// Read the settings file again
    Reload,
    /// Open the Settings app
    Settings {
        /// The page to open, like Bar
        page: Option<String>,
    },
    /// Open the launcher, clipboard history or emoji
    Launcher {
        #[command(subcommand)]
        what: Option<Launcher>,
    },
    /// Open or close a panel: calendar, system, quick, notifications, wallpaper, tray, media, capture, notes, updates, drives, phone, arrangements, screentime, todo, weather, focus, battery
    #[command(subcommand)]
    Panel(Panel),
    /// Show every keyboard shortcut
    Keys,
    /// Open the power menu, or do one of these right away
    Power { what: Option<Power> },
    /// Open a pinned app by its place on the bar
    Pin {
        #[arg(value_parser = clap::value_parser!(u8).range(1..))]
        number: u8,
    },
    /// Do Not Disturb
    Dnd { what: Dnd },
    /// Move things around on the bar
    EditBar,
    /// Lock the screen
    Lock {
        /// Wait until the screen is really covered
        #[arg(long)]
        wait: bool,
    },
    /// Change the wallpaper
    #[command(subcommand)]
    Wallpaper(Wallpaper),
    /// Pick, show and change colours
    #[command(subcommand, visible_alias = "color")]
    Colour(Colour),
    /// Apps that get your colours
    #[command(subcommand)]
    Apps(Apps),
    /// Change the sound volume
    #[command(subcommand)]
    Volume(Volume),
    /// Change the screen brightness
    #[command(subcommand)]
    Brightness(Brightness),
    /// Control what's playing
    Media { what: Media },
    /// Warm colours for the evening
    Nightlight { what: Switch },
    /// Keep the computer awake
    Caffeine { what: Switch },
    /// Hide a window and bring it back
    Scratchpad { what: Scratchpad },
    /// Name a workspace
    #[command(subcommand)]
    Workspace(Workspace),
    /// Things you copied before
    #[command(subcommand)]
    Clipboard(Clipboard),
    /// See and add events
    #[command(subcommand)]
    Calendar(Calendar),
    /// Start a timer
    Timer { minutes: f64, label: Vec<String> },
    /// Light a focus candle, or see how many you burnt
    Focus { what: Option<Focus> },
    /// Look away from the screen for a moment
    Break,
    /// Things you have to do
    #[command(subcommand)]
    Todo(Todo),
    /// The forecast. Off until you pick a place
    Weather {
        #[command(subcommand)]
        what: Option<Weather>,
    },
    /// Save everything of yours in one file, or put it back
    #[command(subcommand)]
    Backup(Backup),
    /// Mouse cursors: pick one, or get more from a file or the KDE Store
    #[command(subcommand)]
    Cursor(Themes),
    /// Icons of apps and files: the same, for icon themes
    #[command(subcommand)]
    Icons(Themes),
    /// Dress the bird, or make it spin
    #[command(subcommand)]
    Bird(Bird),
    /// Stop the timer
    TimerStop,
    /// Take a screenshot
    Screenshot { what: Screenshot },
    /// Record the screen, an area or a GIF. Run it again to stop
    Record { what: Record },
    /// Copy text you can see but can't select
    CopyText,
    /// Read a QR code from the screen
    ReadCode,
    /// Measure something on the screen
    Ruler,
    /// Draw on a picture
    Annotate { file: PathBuf },
    /// Open the app you closed last
    Reopen,
    /// Keep this window on every workspace, or stop that
    Sticky,
    /// Turn off what gets in the way of a game
    Game { what: Switch },
    /// Share this computer's internet over Wi-Fi
    Hotspot { what: OnOff },
    /// List what can be updated. It installs nothing
    Updates,
    /// Show or hide the on-screen keyboard
    Keyboard,
    /// Add and move things on the desktop
    EditDesktop,
    /// Open a terminal
    Terminal {
        /// A command to run in it
        #[arg(trailing_var_arg = true, allow_hyphen_values = true)]
        command: Vec<String>,
    },
    /// Open your files
    Files,
    /// Save, share and use looks
    #[command(subcommand)]
    Look(Look),
    /// Turn plugins on and off, or make one
    #[command(subcommand)]
    Plugin(Plugin),
    /// Check that everything Waxwing needs is there
    Doctor {
        /// Also save it to a file, without your name or Wi-Fi names
        #[arg(long, value_name = "FILE", num_args = 0..=1, default_missing_value = "waxwing-report.txt")]
        report: Option<PathBuf>,
    },
    /// Print the file that lets your shell complete commands with Tab
    Completions { shell: clap_complete::Shell },

    // These are for Waxwing itself.
    #[command(hide = true)]
    ClipboardStore,
    #[command(hide = true)]
    RunShell,
    #[command(hide = true)]
    RunLock,
}

#[derive(Subcommand)]
enum Launcher {
    /// Open or close it
    Toggle,
    /// Open it with your clipboard history
    Clipboard,
    /// Open it with emoji
    Emoji,
}

#[derive(Subcommand)]
enum Panel {
    /// Open it, or close it if it's open
    Toggle { name: String },
    Open { name: String },
    Close { name: String },
}

#[derive(Clone, Copy, ValueEnum)]
enum Power {
    Sleep,
    Shutdown,
    Restart,
    Logout,
    Hibernate,
}

#[derive(Clone, Copy, ValueEnum)]
enum Dnd {
    On,
    Off,
    Toggle,
    Status,
}

#[derive(Clone, Copy, ValueEnum)]
enum Switch {
    On,
    Off,
    Toggle,
}

#[derive(Clone, Copy, ValueEnum)]
enum OnOff {
    On,
    Off,
}

#[derive(Subcommand)]
enum Wallpaper {
    /// Use a picture
    Set {
        file: PathBuf,
        /// Only on this monitor, like DP-1
        #[arg(long)]
        monitor: Option<String>,
    },
    /// Use the next picture from your folders
    Next,
    /// List the pictures in your folders
    List,
    /// Show which one is used now
    Current,
}

#[derive(Subcommand)]
enum Colour {
    /// Click on the screen to copy a colour
    Pick,
    /// Make all the colours from this one, like c8515f
    From { hex: String },
    /// List the ready-made palettes
    Palettes,
    /// Show the colours in use now
    Show,
}

#[derive(Subcommand)]
enum Apps {
    /// List the apps that can use your colours
    List,
    /// Add Waxwing's colours to an app's own settings
    Connect { id: String },
}

#[derive(Subcommand)]
enum Volume {
    Up,
    Down,
    /// Mute, or unmute
    Mute,
    /// Mute or unmute the microphone
    MicMute,
    /// Set it in percent
    Set {
        #[arg(value_parser = clap::value_parser!(u8).range(0..=150))]
        percent: u8,
    },
}

#[derive(Subcommand)]
enum Brightness {
    Up,
    Down,
    /// Set it in percent
    Set {
        #[arg(value_parser = clap::value_parser!(u8).range(1..=100))]
        percent: u8,
    },
}

#[derive(Clone, Copy, ValueEnum)]
enum Media {
    PlayPause,
    Next,
    Previous,
}

#[derive(Clone, Copy, ValueEnum)]
enum Scratchpad {
    /// Hide the window you're using
    Send,
    /// Bring it back, or hide it again
    Toggle,
}

#[derive(Subcommand)]
enum Workspace {
    /// Name this workspace. Use "" to take the name away
    Name {
        #[arg(required = true)]
        text: Vec<String>,
    },
    /// Save which apps are here and how they're lined up
    Save { name: String },
    /// Open a saved one on a new workspace
    Open { name: String },
    /// List the saved ones
    List,
    /// Delete a saved one
    Delete { name: String },
}

#[derive(Subcommand)]
enum Clipboard {
    /// List what you copied, newest first
    List,
    /// Copy something from the list again
    Copy {
        /// Its number in the list
        id: String,
    },
    /// Forget everything that isn't pinned
    Clear,
    /// Stop remembering for a while
    Private { what: OnOff },
}

#[derive(Subcommand)]
enum Calendar {
    /// Add an event in your own words
    Add {
        #[arg(required = true)]
        text: Vec<String>,
    },
    /// List what's coming up
    List {
        #[arg(long, default_value_t = 7)]
        days: u64,
    },
    /// Find out the date of something like "next friday"
    Jump {
        #[arg(required = true)]
        text: Vec<String>,
    },
}

#[derive(Clone, Copy, ValueEnum)]
enum Focus {
    /// Go on to the rest, or to the next candle
    Skip,
    /// How many candles you burnt this week
    Stats,
}

#[derive(Subcommand)]
enum Todo {
    /// Add something, like: waxwing todo add essay friday 5pm
    Add {
        #[arg(required = true)]
        text: Vec<String>,
    },
    /// See the list
    List,
    /// Finish one, by its number. Again to take that back
    Done { number: usize },
    /// Take one off the list
    Delete { number: usize },
    /// Take everything that's done off the list
    Clear,
}

#[derive(Subcommand)]
enum Weather {
    /// Pick a place and turn it on
    Set {
        #[arg(required = true)]
        place: Vec<String>,
    },
    /// Turn it off
    Off,
}

#[derive(Subcommand)]
enum Themes {
    /// The ones you have
    List,
    /// Use one of them
    Use { name: String },
    /// Look in the KDE Store. This goes online
    Find { words: Vec<String> },
    /// Download one from the KDE Store and use it
    Get {
        /// Its number from "find", or a store.kde.org link
        which: String,
        /// Which file, when there are several
        file: Option<u64>,
    },
    /// Use a .tar.gz, .tar.xz or .zip that you downloaded
    Import { file: PathBuf },
    /// Delete one that came from a file or the store
    Remove { name: String },
}

#[derive(Subcommand)]
enum Backup {
    /// Save everything in this file
    Save { file: PathBuf },
    /// Put a backup back. Only use ones you made
    Restore { file: PathBuf },
}

#[derive(Subcommand)]
enum Bird {
    /// Use the 3D bird that turns around
    Spin { what: OnOff },
    /// Dress it: auto, none, scarf, bowtie, glasses, headphones, party, santa, crown or flower
    Wear { what: String },
}

#[derive(Clone, Copy, PartialEq, ValueEnum)]
enum Record {
    Area,
    Screen,
    /// A GIF of an area
    Gif,
    Stop,
}

#[derive(Clone, Copy, ValueEnum)]
enum Screenshot {
    /// Choose a part of the screen
    Area,
    Screen,
    Window,
}

#[derive(Subcommand)]
enum Look {
    /// Save your colours, layout and wallpaper in one file
    Save { file: PathBuf },
    /// Show what a look would change
    Show { file: PathBuf },
    /// Use a look
    Apply { file: PathBuf },
    /// Go back to how it was before the last look
    Undo,
    /// List the looks that come with Waxwing
    List,
    /// Use one of those, like: waxwing look use bonfire
    Use { id: String },
    /// Roll the dice
    Surprise,
}

#[derive(Subcommand)]
enum Plugin {
    /// List your plugins
    List,
    /// Turn a plugin on
    On { id: String },
    /// Turn a plugin off
    Off { id: String },
    /// Make a new one from a template
    New { name: String },
}

/// The word for an option, like "play-pause".
fn word(option: impl ValueEnum) -> String {
    option.to_possible_value().map(|value| value.get_name().to_string()).unwrap_or_default()
}

fn main() -> ExitCode {
    let cli = match Cli::try_parse() {
        Ok(cli) => cli,
        Err(problem) => {
            // --help and --version end up here too, and those aren't mistakes.
            problem.print().ok();
            return if problem.use_stderr() { ExitCode::FAILURE } else { ExitCode::SUCCESS };
        }
    };
    match run(cli.command, cli.json) {
        Ok(()) => ExitCode::SUCCESS,
        Err(problem) => {
            eprintln!("{problem}");
            ExitCode::FAILURE
        }
    }
}

fn run(command: Commands, as_json: bool) -> Done {
    match command {
        Commands::Start => session::start(),
        Commands::Stop => session::stop(),
        Commands::Restart => session::restart(),
        Commands::Status => session::status(as_json),
        Commands::Version => {
            show_version(as_json);
            Ok(())
        }
        Commands::RunShell => session::run_shell(),
        Commands::RunLock => session::run_lock(),
        Commands::Lock { wait } => session::lock(wait),
        Commands::Settings { page } => session::settings(page.as_deref()),
        Commands::Terminal { command } => session::terminal(&command),
        Commands::Files => session::files(),

        Commands::Get { key } => values::get(key.as_deref(), as_json),
        Commands::Set { key, value } => values::set(&key, &value),
        Commands::Reset { key } => values::reset(&key),
        Commands::Reload => values::reload(),

        Commands::Launcher { what } => tell_shell(
            "launcher",
            &[match what.unwrap_or(Launcher::Toggle) {
                Launcher::Toggle => "toggle",
                Launcher::Clipboard => "clipboard",
                Launcher::Emoji => "emoji",
            }],
        ),
        Commands::Panel(what) => match what {
            Panel::Toggle { name } => session::panel("toggle", &name),
            Panel::Open { name } => session::panel("open", &name),
            Panel::Close { name } => session::panel("close", &name),
        },
        Commands::Keys => tell_shell("keys", &[]),
        Commands::EditBar => tell_shell("edit-bar", &[]),
        Commands::Pin { number } => tell_shell("pin", &[&number.to_string()]),
        Commands::Media { what } => tell_shell("media", &[&word(what)]),
        Commands::Power { what: None } => tell_shell("power", &[]),
        Commands::Power { what: Some(what) } => tell("power", json!({ "what": word(what) })),
        Commands::Dnd { what } => do_not_disturb(what, as_json),

        Commands::Volume(what) => change_volume(what),
        Commands::Brightness(what) => change_brightness(what),
        Commands::Nightlight { what } => night_light(what),
        Commands::Caffeine { what } => caffeine(what),
        Commands::Screenshot { what } => tell("screenshot", json!({ "what": word(what) })),
        Commands::Scratchpad { what } => tell(&format!("scratchpad.{}", word(what)), json!({})),
        Commands::Workspace(what) => match what {
            Workspace::Name { text } => session::name_workspace(&text.join(" ")),
            Workspace::Save { name } => extras::save_workspace(&name),
            Workspace::Open { name } => tell("arrangement.open", json!({ "name": name })),
            Workspace::List => extras::list_workspaces(as_json),
            Workspace::Delete { name } => tell("arrangement.delete", json!({ "name": name })),
        },
        Commands::Record { what } => extras::record(what == Record::Stop, &word(what)),
        Commands::CopyText => extras::read_screen("capture.text"),
        Commands::ReadCode => extras::read_screen("capture.code"),
        Commands::Ruler => tell_shell("ruler", &[]),
        Commands::Annotate { file } => session::annotate(&file),
        Commands::Reopen => tell("reopen", json!({})),
        Commands::Sticky => extras::sticky(),
        Commands::Game { what } => extras::game(switch_args(what)),
        Commands::Hotspot { what } => extras::hotspot(matches!(what, OnOff::On)),
        Commands::Updates => extras::updates(as_json),
        Commands::Keyboard => tell("keyboard", json!({})),
        Commands::EditDesktop => tell_shell("edit-desktop", &[]),

        Commands::Wallpaper(what) => match what {
            Wallpaper::Set { file, monitor } => colours::set_wallpaper(&file, monitor.as_deref()),
            Wallpaper::Next => colours::next_wallpaper(),
            Wallpaper::List => colours::list_wallpapers(as_json),
            Wallpaper::Current => colours::current_wallpaper(as_json),
        },
        Commands::Colour(what) => match what {
            Colour::Pick => colours::pick(as_json),
            Colour::From { hex } => colours::from(&hex),
            Colour::Palettes => colours::palettes(as_json),
            Colour::Show => colours::show(as_json),
        },
        Commands::Apps(what) => match what {
            Apps::List => colours::list_apps(as_json),
            Apps::Connect { id } => colours::connect_app(&id),
        },
        Commands::Look(what) => match what {
            Look::Save { file } => colours::save_look(&file),
            Look::Show { file } => colours::show_look(&file, as_json),
            Look::Apply { file } => colours::apply_look(&file),
            Look::Undo => colours::undo_look(),
            Look::List => colours::list_looks(as_json),
            Look::Use { id } => {
                tell("look.use", json!({ "id": id }))?;
                say("To go back: waxwing look undo");
                Ok(())
            }
            Look::Surprise => {
                tell("look.surprise", json!({}))?;
                say("Rolled the dice. To go back: waxwing look undo");
                Ok(())
            }
        },

        Commands::Clipboard(what) => match what {
            Clipboard::List => clipboard::list(as_json),
            Clipboard::Copy { id } => clipboard::copy(&id),
            Clipboard::Clear => clipboard::clear(),
            Clipboard::Private { what } => clipboard::private(matches!(what, OnOff::On)),
        },
        Commands::ClipboardStore => clipboard::store(),

        Commands::Calendar(what) => match what {
            Calendar::Add { text } => calendar::add(&text, as_json),
            Calendar::List { days } => calendar::list(days, as_json),
            Calendar::Jump { text } => calendar::jump(&text, as_json),
        },
        Commands::Timer { minutes, label } => calendar::timer(minutes, &label),
        Commands::Focus { what: None } => calendar::focus(),
        Commands::Focus { what: Some(Focus::Skip) } => tell("focus.skip", json!({})),
        Commands::Focus { what: Some(Focus::Stats) } => daily::focus_stats(as_json),
        Commands::Break => tell("break.now", json!({})),
        Commands::Todo(what) => match what {
            Todo::Add { text } => daily::todo_add(&text),
            Todo::List => daily::todo_list(as_json),
            Todo::Done { number } => daily::todo_change("todo.done", number),
            Todo::Delete { number } => daily::todo_change("todo.delete", number),
            Todo::Clear => tell("todo.clear", json!({})),
        },
        Commands::Weather { what } => match what {
            None => daily::weather(as_json),
            Some(Weather::Set { place }) => daily::weather_set(&place),
            Some(Weather::Off) => tell("set", json!({ "key": "weather.on", "value": false })),
        },
        Commands::Backup(what) => match what {
            Backup::Save { file } => daily::backup("backup.save", &file),
            Backup::Restore { file } => daily::backup("backup.restore", &file),
        },
        Commands::Cursor(what) => themes(&daily::CURSORS, what, as_json),
        Commands::Icons(what) => themes(&daily::ICONS, what, as_json),
        Commands::Bird(what) => match what {
            Bird::Spin { what } => tell("set", json!({ "key": "look.spin", "value": matches!(what, OnOff::On) })),
            Bird::Wear { what } => tell("set", json!({ "key": "look.outfit", "value": what })),
        },
        Commands::TimerStop => calendar::stop_timer(),

        Commands::Plugin(what) => match what {
            Plugin::List => plugins::list(as_json),
            Plugin::On { id } => plugins::switch(&id, true),
            Plugin::Off { id } => plugins::switch(&id, false),
            Plugin::New { name } => plugins::new(&name),
        },

        Commands::Doctor { report } => doctor::run(report.as_deref(), as_json),
        Commands::Completions { shell } => {
            let mut script = Vec::new();
            clap_complete::generate(shell, &mut Cli::command(), "waxwing", &mut script);
            say(String::from_utf8_lossy(&script).trim_end());
            Ok(())
        }
    }
}

fn show_version(as_json: bool) {
    let version = env!("CARGO_PKG_VERSION");
    if as_json {
        talk::say_json(&json!({ "version": version, "protocol": waxwing_proto::PROTOCOL }));
    } else {
        say(format!("waxwing {version}"));
    }
}

/// This is a normal setting, so it also shows up in the Settings app.
fn do_not_disturb(what: Dnd, as_json: bool) -> Done {
    let key = "notifications.dnd";
    let now = ask("get", json!({ "key": key }))? == true;
    let new = match what {
        Dnd::On => true,
        Dnd::Off => false,
        Dnd::Toggle => !now,
        Dnd::Status => now,
    };
    if new != now {
        tell("set", json!({ "key": key, "value": new }))?;
    }
    if as_json {
        talk::say_json(&json!(new));
    } else {
        say(if new { "Do Not Disturb is on." } else { "Do Not Disturb is off." });
    }
    Ok(())
}

fn change_volume(what: Volume) -> Done {
    let args = match what {
        Volume::Up => json!({ "what": "up" }),
        Volume::Down => json!({ "what": "down" }),
        Volume::Mute => json!({ "what": "mute" }),
        Volume::MicMute => json!({ "what": "mic-mute" }),
        // waxwingd counts from 0 to 1.
        Volume::Set { percent } => json!({ "what": "set", "value": f64::from(percent) / 100.0 }),
    };
    tell("volume", args)
}

fn change_brightness(what: Brightness) -> Done {
    let args = match what {
        Brightness::Up => json!({ "what": "up" }),
        Brightness::Down => json!({ "what": "down" }),
        Brightness::Set { percent } => json!({ "what": "set", "value": f64::from(percent) / 100.0 }),
    };
    tell("brightness", args)
}

/// Leaving "on" out means flip it.
fn switch_args(what: Switch) -> serde_json::Value {
    match what {
        Switch::On => json!({ "on": true }),
        Switch::Off => json!({ "on": false }),
        Switch::Toggle => json!({}),
    }
}

fn night_light(what: Switch) -> Done {
    tell("nightlight", switch_args(what))?;
    let on = topic("nightlight")? == true;
    if matches!(what, Switch::On) && !on {
        return Err("Night light didn't turn on. It needs gammastep. To check, run: waxwing doctor".to_string());
    }
    say(if on { "Night light is on." } else { "Night light is off." });
    Ok(())
}

fn caffeine(what: Switch) -> Done {
    tell("caffeine", switch_args(what))?;
    let on = topic("caffeine")? == true;
    say(if on { "Staying awake. To stop: waxwing caffeine off" } else { "The computer can sleep again." });
    Ok(())
}

/// Cursor themes and icon themes have the same commands.
fn themes(kind: &daily::Kind, what: Themes, as_json: bool) -> Done {
    match what {
        Themes::List => kind.list(as_json),
        Themes::Use { name } => tell("set", json!({ "key": kind.setting, "value": name })),
        Themes::Find { words } => kind.find(&words.join(" "), as_json),
        Themes::Get { which, file } => kind.get(&which, file),
        Themes::Import { file } => kind.import(&file),
        Themes::Remove { name } => kind.ask("remove", json!({ "id": name })).map(|_| ()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_commands_make_sense_to_clap() {
        Cli::command().debug_assert();
    }

    /// Goes through data/binds.kdl and tries every command in it.
    #[test]
    fn every_shortcut_runs_a_real_command() {
        let binds = include_str!("../../../data/binds.kdl");
        let mut found = 0;
        for line in binds.lines().filter(|line| !line.trim().starts_with("//")) {
            let Some((_, rest)) = line.split_once("spawn \"waxwing\"") else { continue };
            let rest = rest.split(';').next().unwrap_or("");
            // The words are the parts between quotes.
            let words = rest.split('"').skip(1).step_by(2);
            let result = Cli::try_parse_from(std::iter::once("waxwing").chain(words));
            assert!(result.is_ok(), "this shortcut doesn't work: {line}");
            found += 1;
        }
        assert!(found > 30, "only found {found}");
    }

    #[test]
    fn typing_things() {
        let good = |line: &str| Cli::try_parse_from(line.split(' ')).is_ok();
        assert!(good("waxwing set input.pointer_speed -0.5"));
        assert!(good("waxwing color show --json"));
        assert!(good("waxwing doctor --report"));
        assert!(good("waxwing doctor --report /tmp/a.txt"));
        assert!(good("waxwing timer 10 green tea"));
        assert!(good("waxwing terminal htop --tree"));
        assert!(good("waxwing power"));
        assert!(!good("waxwing power explode"));
        assert!(!good("waxwing pin 0"));
        assert!(!good("waxwing volume set 900"));
        assert!(!good("waxwing calendar add"));
    }
}
