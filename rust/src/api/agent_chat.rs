use umbrella_core::agent_chat::{
    ChatEventKind, ChatStatus, Selection, SendMessage, encode_chat_view, parse_agent_id,
};

use super::core::core;
use crate::frb_generated::StreamSink;

pub struct ChatRoomView {
    pub session_id: String,
    pub project_id: Option<String>,
    pub project_name: Option<String>,
    pub repository_path: Option<String>,
    pub agent_available: bool,
}

pub struct ChatEventView {
    pub session_id: String,
    pub kind: String,
    pub text: Option<String>,
    pub status: Option<String>,
    pub authentication_required: bool,
    pub unknown_session: bool,
}

pub async fn prepare_chat_room() -> anyhow::Result<ChatRoomView> {
    let core = core()?;
    let project = core.project_config().active_specs_repository()?;
    let service = core.agent_chat()?;
    let mut room = service.prepare_room(project).await;
    if let Some(project_id) = &room.project_id {
        room.session_id = match service.list_sessions(project_id, "")?.into_iter().next() {
            Some(session) => session.id,
            None => service.create_session(project_id)?.id,
        };
    }
    Ok(ChatRoomView {
        session_id: room.session_id,
        project_id: room.project_id,
        project_name: room.project_name,
        repository_path: room.repository_path,
        agent_available: room.agent_available,
    })
}

pub async fn send_chat_message(
    session_id: String,
    project_id: String,
    text: String,
    agent: String,
    model: Option<String>,
    effort: Option<String>,
    attachments: Vec<String>,
    confirm_partial_context: bool,
    sink: StreamSink<ChatEventView>,
) -> anyhow::Result<()> {
    let core = core()?;
    let service = core.agent_chat()?.clone();
    let project = core.project_config().active_specs_repository()?;
    let selection = Selection {
        attachments: attachments.into_iter().map(Into::into).collect(),
        agent: parse_agent_id(&agent)?,
        model,
        effort,
        confirm_partial_context,
    };
    flutter_rust_bridge::spawn(async move {
        let input = SendMessage {
            session_id: session_id.clone(),
            project_id,
            text,
        };
        let result = service
            .send_selected(project, input, selection, |event| {
                let (kind, text, status, authentication_required, unknown_session) =
                    match event.kind {
                        ChatEventKind::ChangesUpdated => {
                            ("changes_updated", None, None, false, false)
                        }
                        ChatEventKind::ResponseStarted => {
                            ("response_started", None, None, false, false)
                        }
                        ChatEventKind::TextDelta(text) => {
                            ("text_delta", Some(text), None, false, false)
                        }
                        ChatEventKind::MessageIdentified(id) => {
                            ("message_identified", Some(id), None, false, false)
                        }
                        ChatEventKind::ModelChanged(model) => {
                            ("model_changed", Some(model), None, false, false)
                        }
                        ChatEventKind::ModelIdentified(model) => {
                            ("model_identified", Some(model), None, false, false)
                        }
                        ChatEventKind::ActionUpdated(action) => (
                            "action_updated",
                            encode_chat_view(&action).ok(),
                            None,
                            false,
                            false,
                        ),
                        ChatEventKind::ContextUpdated(reading) => (
                            "context_updated",
                            encode_chat_view(&reading).ok(),
                            None,
                            false,
                            false,
                        ),
                        ChatEventKind::UsageUpdated(reading) => (
                            "usage_updated",
                            encode_chat_view(&reading).ok(),
                            None,
                            false,
                            false,
                        ),
                        ChatEventKind::CompactionFinished { automatic, summary } => (
                            "compaction_finished",
                            summary,
                            Some(if automatic { "automatic" } else { "manual" }.into()),
                            false,
                            false,
                        ),
                        ChatEventKind::ResponseFinished {
                            status,
                            provider_message,
                            authentication_required,
                            unknown_session,
                        } => {
                            let status = match status {
                                ChatStatus::Completed => "completed",
                                ChatStatus::Stopped => "stopped",
                                ChatStatus::Failed => "failed",
                                ChatStatus::Rejected => "rejected",
                            };
                            (
                                "response_finished",
                                provider_message,
                                Some(status.into()),
                                authentication_required,
                                unknown_session,
                            )
                        }
                    };
                let _ = sink.add(ChatEventView {
                    session_id: event.session_id,
                    kind: kind.into(),
                    text,
                    status,
                    authentication_required,
                    unknown_session,
                });
            })
            .await;
        if let Err(error) = result {
            let _ = sink.add(ChatEventView {
                session_id,
                kind: "error".into(),
                text: Some(error.to_string()),
                status: None,
                authentication_required: false,
                unknown_session: false,
            });
        }
    });
    Ok(())
}

pub async fn stop_chat_response(session_id: String) -> anyhow::Result<()> {
    core()?
        .agent_chat()?
        .stop_project_response(&active_project()?.project_id, &session_id)?;
    Ok(())
}

pub async fn list_session_changes(session_id: String) -> anyhow::Result<String> {
    let project = active_project()?.project_id;
    let service = core()?.agent_chat()?.clone();
    tokio::task::spawn_blocking(move || {
        Ok(encode_chat_view(&service.list_session_changes(&project, &session_id)?)?)
    }).await?
}

pub async fn get_change_diff(session_id: String, path: String, split: bool, chunk: u32) -> anyhow::Result<String> {
    let project = active_project()?.project_id;
    let service = core()?.agent_chat()?.clone();
    tokio::task::spawn_blocking(move || {
        Ok(encode_chat_view(&service.get_change_diff(&project, &session_id, &path, split, chunk.into())?)?)
    }).await?
}

pub async fn get_preview(session_id: String, path: String, chunk: u32) -> anyhow::Result<String> {
    let project = active_project()?.project_id;
    let service = core()?.agent_chat()?.clone();
    tokio::task::spawn_blocking(move || {
        Ok(encode_chat_view(&service.get_preview(&project, &session_id, &path, chunk.into())?)?)
    }).await?
}

fn active_project() -> anyhow::Result<umbrella_core::project_config::ActiveSpecsRepository> {
    core()?
        .project_config()
        .active_specs_repository()?
        .ok_or_else(|| anyhow::anyhow!("repository_missing"))
}

pub async fn list_chat_agents() -> anyhow::Result<String> {
    let project = active_project()?;
    Ok(encode_chat_view(
        &core()?
            .agent_chat()?
            .list_agents(project.path.as_deref())
            .await?,
    )?)
}

pub async fn list_chat_skills(agent: String) -> anyhow::Result<String> {
    let project = active_project()?;
    let path = project.path.ok_or_else(|| anyhow::anyhow!("repository_missing"))?;
    Ok(encode_chat_view(&core()?.agent_chat()?.list_skills(&path, parse_agent_id(&agent)?))?)
}

pub async fn read_chat_branch(project_id: String) -> anyhow::Result<Option<String>> {
    Ok(core()?
        .project_config()
        .active_specs_branch(&project_id)
        .await)
}

pub async fn set_chat_agent_enabled(agent: String, enabled: bool) -> anyhow::Result<()> {
    Ok(core()?
        .agent_chat()?
        .set_agent_enabled(parse_agent_id(&agent)?, enabled)?)
}

pub async fn list_chat_sessions(search: String) -> anyhow::Result<String> {
    Ok(encode_chat_view(
        &core()?
            .agent_chat()?
            .list_sessions(&active_project()?.project_id, &search)?,
    )?)
}

pub async fn create_chat_session() -> anyhow::Result<String> {
    let session = core()?
        .agent_chat()?
        .create_session(&active_project()?.project_id)?;
    Ok(session.id)
}

pub async fn open_chat_session(id: String) -> anyhow::Result<String> {
    Ok(encode_chat_view(
        &core()?
            .agent_chat()?
            .open_session(&active_project()?.project_id, &id)?,
    )?)
}

pub async fn rename_chat_session(id: String, title: String) -> anyhow::Result<()> {
    Ok(core()?
        .agent_chat()?
        .rename_session(&active_project()?.project_id, &id, &title)?)
}

pub async fn delete_chat_session(id: String) -> anyhow::Result<()> {
    Ok(core()?
        .agent_chat()?
        .delete_session(&active_project()?.project_id, &id)
        .await?)
}

pub async fn compact_chat_session(id: String) -> anyhow::Result<String> {
    let project = active_project()?;
    let path = project
        .path
        .ok_or_else(|| anyhow::anyhow!("repository_missing"))?;
    Ok(core()?
        .agent_chat()?
        .compact_session(&project.project_id, &id, &path)
        .await?)
}

pub async fn refresh_chat_usage() -> anyhow::Result<String> {
    let project = active_project()?;
    Ok(encode_chat_view(
        &core()?
            .agent_chat()?
            .refresh_usage(project.path.as_deref())
            .await?,
    )?)
}
