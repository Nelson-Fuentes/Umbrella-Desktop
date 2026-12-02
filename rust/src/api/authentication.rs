use flutter_rust_bridge::for_generated::futures::{Stream, StreamExt, pin_mut, stream};
use umbrella_core::authentication as core_auth;

use super::core::core;
use crate::frb_generated::StreamSink;

pub struct ProviderView {
    pub id: String,
    pub display_name: String,
    pub status: String,
}

pub struct LoginChallengeView {
    pub attempt_id: String,
    pub kind: String,
    pub user_code: Option<String>,
    pub verification_uri: Option<String>,
    pub expires_in_secs: u32,
    pub poll_interval_secs: u32,
}

pub struct UserView {
    pub id: String,
    pub display_name: String,
    pub login: String,
    pub avatar_url: Option<String>,
    pub verified_email: Option<String>,
    pub provider_id: String,
}

pub struct SessionView {
    pub session_id: String,
    pub user: UserView,
    pub created_at: String,
}

pub struct PollOutcomeView {
    pub kind: String,
    pub next_poll_in_secs: Option<u32>,
    pub session: Option<SessionView>,
    pub reason: Option<String>,
    pub message: Option<String>,
}

pub struct SessionEventView {
    pub kind: String,
    pub session: Option<SessionView>,
}

fn session_view(value: core_auth::SessionView) -> SessionView {
    SessionView {
        session_id: value.session_id,
        created_at: value.created_at,
        user: UserView {
            id: value.user.id,
            display_name: value.user.display_name,
            login: value.user.login,
            avatar_url: value.user.avatar_url,
            verified_email: value.user.verified_email,
            provider_id: value.user.provider_id,
        },
    }
}

fn core_error(value: core_auth::CoreErrorView) -> anyhow::Error {
    anyhow::anyhow!("{}", value.code)
}

pub async fn list_providers() -> anyhow::Result<Vec<ProviderView>> {
    Ok(core()?
        .login()
        .list_providers()
        .await
        .into_iter()
        .map(|value| ProviderView {
            id: value.id,
            display_name: value.display_name,
            status: value.status,
        })
        .collect())
}

pub async fn begin_login(provider_id: String) -> anyhow::Result<LoginChallengeView> {
    let value = core()?
        .login()
        .begin_login(&provider_id)
        .await
        .map_err(core_error)?;
    Ok(LoginChallengeView {
        attempt_id: value.attempt_id,
        kind: value.kind,
        user_code: value.user_code,
        verification_uri: value.verification_uri,
        expires_in_secs: value.expires_in_secs,
        poll_interval_secs: value.poll_interval_secs,
    })
}

pub async fn poll_login(attempt_id: String) -> anyhow::Result<PollOutcomeView> {
    use core_auth::PollOutcomeView as Outcome;
    let outcome = core()?
        .login()
        .poll_login(&attempt_id)
        .await
        .map_err(core_error)?;
    let (kind, next_poll_in_secs, session, reason, message) = match outcome {
        Outcome::Pending { next_poll_in_secs } => {
            ("pending", Some(next_poll_in_secs), None, None, None)
        }
        Outcome::Authenticated { session } => (
            "authenticated",
            None,
            Some(session_view(session)),
            None,
            None,
        ),
        Outcome::Failed { reason, message } => ("failed", None, None, Some(reason), Some(message)),
    };
    Ok(PollOutcomeView {
        kind: kind.into(),
        next_poll_in_secs,
        session,
        reason,
        message,
    })
}

pub async fn cancel_login(attempt_id: String) -> anyhow::Result<()> {
    core()?.login().cancel_login(&attempt_id).await;
    Ok(())
}

pub async fn restore_session() -> anyhow::Result<Option<SessionView>> {
    Ok(core()?.sessions().restore_session().await.map(session_view))
}

pub async fn current_session() -> anyhow::Result<Option<SessionView>> {
    Ok(core()?
        .session_query()
        .current_session()
        .await
        .map(session_view))
}

pub async fn logout() -> anyhow::Result<()> {
    core()?.sessions().logout().await.map_err(core_error)
}

pub async fn session_events(sink: StreamSink<SessionEventView>) -> anyhow::Result<()> {
    let events = core()?.sessions().subscribe_events();
    // Finish the bridge call once subscribed so its reply port can close.
    flutter_rust_bridge::spawn(async move {
        let events = stream::unfold(events, |mut events| async {
            Some((events.recv().await, events))
        });
        forward_session_events(events, |event| sink.add(event).is_ok()).await;
    });
    Ok(())
}

async fn forward_session_events(
    events: impl Stream<Item = Result<core_auth::SessionEventView, core_auth::SessionEventsError>>,
    mut send: impl FnMut(SessionEventView) -> bool,
) {
    use core_auth::{SessionEventView as Event, SessionEventsError};

    pin_mut!(events);
    while let Some(event) = events.next().await {
        let (kind, session) = match event {
            Ok(Event::Started { session }) => ("started", Some(session_view(session))),
            Ok(Event::Expired) => ("expired", None),
            Ok(Event::Closed) => ("closed", None),
            Err(SessionEventsError::Lagged(_)) => ("lagged", None),
            Err(SessionEventsError::Closed) => break,
        };
        if !send(SessionEventView {
            kind: kind.into(),
            session,
        }) {
            break;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use core_auth::{SessionEventView as Event, SessionEventsError};

    #[test]
    fn lag_notifies_dart_and_keeps_the_subscription_until_channel_closes() {
        let events = stream::iter([
            Err(SessionEventsError::Lagged(2)),
            Ok(Event::Expired),
            Ok(Event::Closed),
            Err(SessionEventsError::Closed),
            Ok(Event::Closed),
        ]);
        let mut received = Vec::new();
        flutter_rust_bridge::for_generated::futures::executor::block_on(forward_session_events(
            events,
            |event| {
                received.push(event.kind);
                true
            },
        ));
        assert_eq!(received, ["lagged", "expired", "closed"]);
    }
}
