use std::sync::OnceLock;

#[cfg(debug_assertions)]
use umbrella_core::FakeScenario;
use umbrella_core::{CoreConfig, MockProjects, ProviderMode, UmbrellaCore};

static CORE: OnceLock<UmbrellaCore> = OnceLock::new();

pub(super) fn core() -> anyhow::Result<&'static UmbrellaCore> {
    CORE.get().ok_or_else(|| anyhow::anyhow!("internal"))
}

pub struct CoreConfigInput {
    pub github_client_id: String,
    pub data_dir: Option<String>,
    pub mock_projects: String,
    pub provider_mode: String,
    pub fake_scenario: Option<String>,
}

pub async fn init_core(config: CoreConfigInput) -> anyhow::Result<()> {
    let mock_projects = match config.mock_projects.as_str() {
        "default" => MockProjects::Default,
        "empty" => MockProjects::Empty,
        _ => anyhow::bail!("internal: Configuración de proyectos inválida"),
    };
    let provider_mode = match config.provider_mode.as_str() {
        "real" => ProviderMode::Real,
        #[cfg(all(debug_assertions, feature = "test-support"))]
        "fake" => ProviderMode::Fake,
        #[cfg(all(debug_assertions, not(feature = "test-support")))]
        "fake" => anyhow::bail!(
            "internal: El modo de proveedor simulado requiere la feature test-support"
        ),
        #[cfg(not(debug_assertions))]
        "fake" => anyhow::bail!(
            "internal: El modo de proveedor simulado solo está disponible en debug"
        ),
        _ => anyhow::bail!("internal: Configuración de proveedor inválida"),
    };
    #[cfg(debug_assertions)]
    let fake_scenario = if matches!(provider_mode, ProviderMode::Fake) {
        match config.fake_scenario.as_deref().unwrap_or("success") {
            "success" => FakeScenario::Success,
            "denied" => FakeScenario::Denied,
            "expired" => FakeScenario::Expired,
            "provider_unavailable" => FakeScenario::ProviderUnavailable,
            "secure_storage_unavailable" => FakeScenario::SecureStorageUnavailable,
            _ => anyhow::bail!("internal: Escenario de simulación inválido"),
        }
    } else {
        FakeScenario::Success
    };
    if CORE.get().is_none() {
        let core = UmbrellaCore::bootstrap(CoreConfig {
            github_client_id: config.github_client_id,
            data_dir: config.data_dir.map(Into::into),
            mock_projects,
            provider_mode,
            #[cfg(debug_assertions)]
            fake_scenario,
        })
        .map_err(|error| anyhow::anyhow!("{}: {}", error.code, error.message))?;
        let _ = CORE.set(core);
    }
    Ok(())
}

#[cfg(all(test, not(debug_assertions)))]
mod tests {
    #[test]
    fn release_rejects_fake_provider() {
        let mut init = std::pin::pin!(super::init_core(super::CoreConfigInput {
            github_client_id: String::new(),
            data_dir: None,
            mock_projects: "default".into(),
            provider_mode: "fake".into(),
            fake_scenario: Some("success".into()),
        }));
        let mut context = std::task::Context::from_waker(std::task::Waker::noop());
        let std::task::Poll::Ready(Err(error)) =
            std::future::Future::poll(init.as_mut(), &mut context)
        else {
            panic!("expected fake configuration to be rejected immediately");
        };
        assert!(error.to_string().contains("solo está disponible en debug"));
    }
}
