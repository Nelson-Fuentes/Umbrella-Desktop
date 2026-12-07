use std::sync::OnceLock;

use umbrella_core::terminal::TerminalService;

use super::core::core;
use crate::frb_generated::StreamSink;

static TERMINALS: OnceLock<TerminalService> = OnceLock::new();

fn terminals() -> &'static TerminalService {
    TERMINALS.get_or_init(TerminalService::default)
}

pub struct TerminalEventView {
    pub id: String,
    pub project_id: String,
    pub title: String,
    pub running: bool,
    pub bytes: Vec<u8>,
}

pub async fn open_terminal(
    cols: u16,
    rows: u16,
    sink: StreamSink<TerminalEventView>,
) -> anyhow::Result<()> {
    let project = core()?
        .project_config()
        .active_specs_repository()?
        .ok_or_else(|| anyhow::anyhow!("repository_missing"))?;
    let cwd = project
        .path
        .ok_or_else(|| anyhow::anyhow!("repository_missing"))?;
    let (tab, mut output) = terminals().open(&project.project_id, &cwd, cols, rows)?;
    flutter_rust_bridge::spawn(async move {
        let send = |running, bytes| {
            sink.add(TerminalEventView {
                id: tab.id.clone(),
                project_id: tab.project_id.clone(),
                title: tab.title.clone(),
                running,
                bytes,
            })
            .is_ok()
        };
        if send(tab.running, Vec::new()) {
            while let Some(bytes) = output.recv().await {
                if !send(true, bytes) {
                    break;
                }
            }
            let _ = send(false, Vec::new());
        }
        let _ = terminals().close(&tab.project_id, &tab.id);
    });
    Ok(())
}

pub async fn write_terminal(project_id: String, id: String, bytes: Vec<u8>) -> anyhow::Result<()> {
    Ok(terminals().write(&project_id, &id, &bytes)?)
}

pub async fn resize_terminal(
    project_id: String,
    id: String,
    cols: u16,
    rows: u16,
) -> anyhow::Result<()> {
    Ok(terminals().resize(&project_id, &id, cols, rows)?)
}

pub async fn close_terminal(project_id: String, id: String) -> anyhow::Result<()> {
    Ok(terminals().close(&project_id, &id)?)
}

pub async fn paste_terminal_command(
    project_id: String,
    id: String,
    text: String,
    bracketed: bool,
    confirmed_multiline: bool,
) -> anyhow::Result<()> {
    Ok(terminals().paste_command(&project_id, &id, &text, bracketed, confirmed_multiline)?)
}
