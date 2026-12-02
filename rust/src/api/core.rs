use std::sync::OnceLock;

use umbrella_core::{CoreConfig, MockProjects, ProviderMode, UmbrellaCore};

static CORE: OnceLock<UmbrellaCore> = OnceLock::new();

pub struct CoreConfigInput {
    pub github_client_id: String,
    pub data_dir: Option<String>,
    pub mock_projects: String,
    pub provider_mode: String,
}

pub async fn init_core(config: CoreConfigInput) -> anyhow::Result<()> {
    let mock_projects = match config.mock_projects.as_str() {
        "default" => MockProjects::Default,
        "empty" => MockProjects::Empty,
        _ => anyhow::bail!("internal: Configuración de proyectos inválida"),
    };
    let provider_mode = match config.provider_mode.as_str() {
        "real" => ProviderMode::Real,
        "fake" => ProviderMode::Fake,
        _ => anyhow::bail!("internal: Configuración de proveedor inválida"),
    };
    CORE.get_or_init(|| {
        UmbrellaCore::bootstrap(CoreConfig {
            github_client_id: config.github_client_id,
            data_dir: config.data_dir.map(Into::into),
            mock_projects,
            provider_mode,
        })
    });
    Ok(())
}
