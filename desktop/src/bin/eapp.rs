#[macro_use]
extern crate log;

use std::path::PathBuf;

use litewheel_core::sys::eapp::Eapp;
use structopt::StructOpt;

pub type DynResult<T> = Result<T, Box<dyn std::error::Error + Send + Sync>>;

#[derive(StructOpt, Debug)]
#[structopt(name = "litewheel-eapp")]
#[structopt(about = "Run a decrypted iPod clickwheel game headlessly via the EAPP runner.")]
struct Args {
    /// Path to a bundle directory.
    #[structopt(parse(from_os_str))]
    bundle_dir: PathBuf,

    /// Run a fixed number of CPU cycles and then exit.
    #[structopt(long)]
    cycles: Option<usize>,

    /// Kept for script compatibility (the runner is always headless).
    #[structopt(long)]
    headless: bool,

    /// Serve the agent control channel on ADDR (e.g. 127.0.0.1:7777); drive
    /// it with `litewheel-ctl`. Also read from LITEWHEEL_CONTROL / FLIWHEEL_CONTROL.
    #[structopt(long)]
    control: Option<String>,
}

fn main() -> DynResult<()> {
    pretty_env_logger::formatted_builder()
        .filter(None, log::LevelFilter::Error)
        .filter(Some("litewheel"), log::LevelFilter::Trace)
        .filter(Some("fliwheel"), log::LevelFilter::Trace)
        // Per-call import and draw logging costs real frame time; RUST_LOG raises
        // any of these for diagnostics.
        .filter(Some("EAPP_IMPORT"), log::LevelFilter::Warn)
        .filter(Some("EAPP_GL"), log::LevelFilter::Warn)
        .filter(Some("EAPP"), log::LevelFilter::Warn)
        .filter(Some("armv4t_emu"), log::LevelFilter::Warn)
        .parse_filters(&std::env::var("RUST_LOG").unwrap_or_default())
        .init();

    let args = Args::from_args();
    let _ = args.headless;

    let mut system = Eapp::from_bundle_dir(&args.bundle_dir)?;
    if let Some(addr) = args
        .control
        .clone()
        .or_else(|| std::env::var("LITEWHEEL_CONTROL").ok())
        .or_else(|| std::env::var("FLIWHEEL_CONTROL").ok())
    {
        // Headless control runs in lockstep by default (the guest advances only
        // during a `wait`). LITEWHEEL_CONTROL_LOCKSTEP / FLIWHEEL_CONTROL_LOCKSTEP=0/1 overrides.
        let lockstep = match std::env::var("LITEWHEEL_CONTROL_LOCKSTEP")
            .or_else(|_| std::env::var("FLIWHEEL_CONTROL_LOCKSTEP"))
            .as_deref()
        {
            Ok("0") => false,
            Ok("1") => true,
            _ => true,
        };
        system
            .enable_control(&addr, lockstep)
            .map_err(|e| format!("control channel {}: {}", addr, e))?;
        eprintln!("control channel listening on {} (lockstep={})", addr, lockstep);
    }

    if let Ok(spec) = std::env::var("EAPP_GL_TRACE") {
        if let Some((s, e)) = spec.split_once('-') {
            if let (Ok(start), Ok(end)) = (s.parse(), e.parse()) {
                system.set_gl_trace_window(start, end);
                info!(target: "EAPP", "GL trace window enabled for frames {}..={}", start, end);
            }
        }
    }

    let capture_path = std::env::var_os("EAPP_GL_CAPTURE_JSON").map(PathBuf::from);
    if let Some(path) = capture_path.as_ref() {
        let (start, end) = std::env::var("EAPP_GL_CAPTURE_FRAMES")
            .ok()
            .and_then(|spec| {
                spec.split_once('-')
                    .map(|(s, e)| (s.to_string(), e.to_string()))
            })
            .and_then(|(s, e)| Some((s.parse::<u64>().ok()?, e.parse::<u64>().ok()?)))
            .unwrap_or((0, 60));
        let stack_len = std::env::var("EAPP_GL_CAPTURE_STACK_BYTES")
            .ok()
            .and_then(|v| v.parse::<usize>().ok())
            .unwrap_or(0x80);
        let pointer_len = std::env::var("EAPP_GL_CAPTURE_POINTER_BYTES")
            .ok()
            .and_then(|v| v.parse::<usize>().ok())
            .unwrap_or(0x80);
        system.enable_gl_capture(start, end, stack_len, pointer_len);
        info!(target: "EAPP", "GL capture enabled for frames {}..={} -> {}", start, end, path.display());
    }

    let result = match args.cycles {
        Some(cycles) => system.run_cycles(cycles),
        None => system.run(),
    };
    system.log_top_imports(25);
    system.drain_watch_log();
    system.log_dma_stats();
    if std::env::var("EAPP_RAMSCAN").is_ok() {
        system.scan_for_framebuffer();
    }
    if std::env::var("EAPP_STRING_SCAN").is_ok() {
        system.scan_for_strings();
    }
    if let Some(path) = capture_path {
        system
            .write_gl_trace_fixture(&path)
            .map_err(|err| format!("failed to write GL capture {}: {}", path.display(), err))?;
    }
    system.dump_string_trace_totals();
    if let Err(err) = result {
        return Err(format!("fatal eapp error: {:#010x?}", err).into());
    }
    Ok(())
}
