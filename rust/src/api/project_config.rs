use std::{
    sync::atomic::{AtomicBool, Ordering},
    time::Duration,
};

use super::core::core;
use umbrella_core::project_config as pc;

pub enum RepositoryRole {
    Specs,
    Vault,
}

impl From<RepositoryRole> for pc::RepositoryRole {
    fn from(role: RepositoryRole) -> Self {
        match role {
            RepositoryRole::Specs => Self::Specs,
            RepositoryRole::Vault => Self::Vault,
        }
    }
}

impl From<pc::RepositoryRole> for RepositoryRole {
    fn from(role: pc::RepositoryRole) -> Self {
        match role {
            pc::RepositoryRole::Specs => Self::Specs,
            pc::RepositoryRole::Vault => Self::Vault,
        }
    }
}

pub enum SchemaCompatibility {
    Unconfigured,
    UpToDate,
    NeedsUpgrade,
    ToolOutdated,
}

impl From<pc::SchemaCompatibilityStatus> for SchemaCompatibility {
    fn from(status: pc::SchemaCompatibilityStatus) -> Self {
        use pc::SchemaCompatibilityStatus::*;
        match status {
            Unconfigured => Self::Unconfigured,
            UpToDate => Self::UpToDate,
            NeedsUpgrade => Self::NeedsUpgrade,
            ToolOutdated => Self::ToolOutdated,
        }
    }
}

pub struct KnownProjectView {
    pub id: String,
    pub provider: String,
    pub owner: String,
    pub name: String,
    pub display_name: Option<String>,
    pub local_path: Option<String>,
    pub is_active: bool,
    pub last_opened_at: String,
}

impl From<pc::KnownProjectView> for KnownProjectView {
    fn from(view: pc::KnownProjectView) -> Self {
        Self {
            id: view.id,
            provider: view.provider,
            owner: view.owner,
            name: view.name,
            display_name: view.display_name,
            local_path: view.local_path,
            is_active: view.is_active,
            last_opened_at: view.last_opened_at.to_string(),
        }
    }
}

pub struct KnownProjectsView {
    pub projects: Vec<KnownProjectView>,
    pub active_project_id: Option<String>,
}

pub struct RepositoryRefView {
    pub provider: String,
    pub owner: String,
    pub name: String,
    pub private: bool,
    pub origin: String,
}

impl From<pc::RepositoryRefView> for RepositoryRefView {
    fn from(view: pc::RepositoryRefView) -> Self {
        Self {
            provider: view.provider,
            owner: view.owner,
            name: view.name,
            private: view.visibility == pc::RepositoryVisibility::Private,
            origin: match view.origin {
                pc::RepositoryOrigin::ExistingRemote => "existingRemote",
                pc::RepositoryOrigin::CreatedRemote => "createdRemote",
                pc::RepositoryOrigin::PublishedFromLocal => "publishedFromLocal",
            }
            .into(),
        }
    }
}

pub struct RepositoryRefInput {
    pub owner: String,
    pub name: String,
}

impl From<RepositoryRefInput> for pc::RepositoryRefInput {
    fn from(input: RepositoryRefInput) -> Self {
        Self {
            owner: input.owner,
            name: input.name,
        }
    }
}

pub struct CreateRepositoryInput {
    pub role: RepositoryRole,
    pub owner: String,
    pub name: String,
    pub private: bool,
}

impl From<CreateRepositoryInput> for pc::CreateRepositoryInput {
    fn from(input: CreateRepositoryInput) -> Self {
        Self {
            role: input.role.into(),
            owner: input.owner,
            name: input.name,
            visibility: Some(if input.private {
                pc::RepositoryVisibility::Private
            } else {
                pc::RepositoryVisibility::Public
            }),
        }
    }
}

pub struct AdminRepoView {
    pub repository: RepositoryRefView,
    pub linked_as: Option<RepositoryRole>,
}

pub struct AdminRepositoriesView {
    pub repositories: Vec<AdminRepoView>,
}

pub struct LocalRepositoryView {
    pub is_git_repo: bool,
    pub has_remote: bool,
    pub remote_owner: Option<String>,
    pub remote_name: Option<String>,
    pub suggested_name: String,
}

pub struct RecognizedSubmoduleView {
    pub name: String,
    pub path: String,
    pub url: Option<String>,
}

impl From<pc::RecognizedSubmoduleView> for RecognizedSubmoduleView {
    fn from(view: pc::RecognizedSubmoduleView) -> Self {
        Self {
            name: view.name,
            path: view.path,
            url: view.url,
        }
    }
}

pub struct WorkflowStatusView {
    pub name: String,
    pub order: u32,
    pub color_hex: Option<String>,
}

impl From<pc::WorkflowStatusView> for WorkflowStatusView {
    fn from(view: pc::WorkflowStatusView) -> Self {
        Self {
            name: view.name,
            order: view.order as u32,
            color_hex: view.color_hex,
        }
    }
}

pub struct WorkflowStatusInput {
    pub name: String,
    pub color_hex: Option<String>,
}

pub struct WorkflowView {
    pub statuses: Vec<WorkflowStatusView>,
}

pub struct RescanSubmodulesView {
    pub submodules: Vec<RecognizedSubmoduleView>,
}

pub struct ConfigurationView {
    pub schema_version: u32,
    pub specs_repository: RepositoryRefView,
    pub vault_repository: Option<RepositoryRefView>,
    pub vault: Option<VaultView>,
    pub submodules: Vec<RecognizedSubmoduleView>,
    pub workflow: WorkflowView,
    pub updated_at: String,
}

pub struct VaultView {
    pub location: String,
    pub submodule: bool,
    pub repository_url: Option<String>,
}

impl From<pc::VaultView> for VaultView {
    fn from(view: pc::VaultView) -> Self {
        Self {
            location: view.location,
            submodule: view.submodule,
            repository_url: view.repository_url,
        }
    }
}

pub struct ConfigurationDraft {
    pub vault_repository: Option<RepositoryRefView>,
    pub submodules: Vec<RecognizedSubmoduleView>,
    pub workflow: Vec<WorkflowStatusInput>,
}

impl From<pc::ConfigurationView> for ConfigurationView {
    fn from(view: pc::ConfigurationView) -> Self {
        Self {
            schema_version: view.schema_version,
            specs_repository: view.specs_repository.into(),
            vault_repository: view.vault_repository.map(Into::into),
            vault: view.vault.map(Into::into),
            submodules: view.submodules.into_iter().map(Into::into).collect(),
            workflow: WorkflowView {
                statuses: view.workflow.statuses.into_iter().map(Into::into).collect(),
            },
            updated_at: view.updated_at.to_string(),
        }
    }
}

pub struct ProjectConfigView {
    pub local_sync_warning: Option<String>,
    pub project: KnownProjectView,
    pub configuration: Option<ConfigurationView>,
    pub compatibility: SchemaCompatibility,
}

impl From<pc::ProjectConfigView> for ProjectConfigView {
    fn from(view: pc::ProjectConfigView) -> Self {
        let mut configuration = view.configuration;
        if let (Some(config), Some(path)) = (&mut configuration, &view.project.local_path)
            && let Ok(vault) = umbrella_core::knowledge_vault::local_vault_view(std::path::Path::new(path))
        {
            config.vault = vault;
        }
        Self {
            local_sync_warning: view.local_sync_warning,
            project: view.project.into(),
            configuration: configuration.map(Into::into),
            compatibility: view.compatibility.into(),
        }
    }
}

pub struct LoadProjectConfigurationView {
    pub config: Option<ProjectConfigView>,
    pub compatibility: SchemaCompatibility,
    pub current_schema_version: u32,
}

fn project_error(error: pc::ProjectConfigError) -> anyhow::Error {
    anyhow::anyhow!("{error}")
}

pub async fn list_destination_owners() -> anyhow::Result<Vec<String>> {
    core()?
        .project_config()
        .list_destination_owners()
        .await
        .map_err(project_error)
}

pub async fn create_setup_repository(
    input: CreateRepositoryInput,
) -> anyhow::Result<RepositoryRefView> {
    core()?
        .project_config()
        .create_setup_repository(input.into())
        .await
        .map(Into::into)
        .map_err(project_error)
}

pub async fn publish_setup_repository(
    input: CreateRepositoryInput,
    local_path: String,
) -> anyhow::Result<RepositoryRefView> {
    core()?
        .project_config()
        .publish_setup_repository(pc::PublishLocalRepositoryInput {
            repository: input.into(),
            local_path,
        })
        .await
        .map(Into::into)
        .map_err(project_error)
}

pub async fn preview_setup(specs: RepositoryRefInput) -> anyhow::Result<ConfigurationView> {
    core()?
        .project_config()
        .preview_setup(specs.into())
        .await
        .map(Into::into)
        .map_err(project_error)
}

pub async fn confirm_setup(
    specs: RepositoryRefView,
    local_path: Option<String>,
    vault: Option<RepositoryRefView>,
    workflow: Vec<WorkflowStatusInput>,
) -> anyhow::Result<ProjectConfigView> {
    confirm_setup_with_github_project(specs, local_path, vault, workflow, None).await
}

pub async fn confirm_setup_with_github_project(
    specs: RepositoryRefView,
    local_path: Option<String>,
    vault: Option<RepositoryRefView>,
    workflow: Vec<WorkflowStatusInput>,
    github_project_node_id: Option<String>,
) -> anyhow::Result<ProjectConfigView> {
    let display_name = if let Some(node_id) = &github_project_node_id {
        let project = core()?.project_query().preview_add_project("", node_id).await?;
        Some(project.title)
    } else {
        None
    };
    core()?
        .project_config()
        .confirm_setup_with_github_project(
            repository_ref(specs)?,
            local_path,
            vault.map(repository_ref).transpose()?,
            workflow
                .into_iter()
                .map(|status| pc::WorkflowStatusInput {
                    name: status.name,
                    color_hex: status.color_hex,
                })
                .collect(),
            github_project_node_id,
            display_name,
        )
        .await
        .map(Into::into)
        .map_err(project_error)
}

#[flutter_rust_bridge::frb(opaque)]
pub struct CloneJob(pc::CloneCancellation);

#[flutter_rust_bridge::frb(sync)]
pub fn create_clone_job() -> CloneJob {
    CloneJob(pc::CloneCancellation::default())
}

impl CloneJob {
    #[flutter_rust_bridge::frb(sync)]
    pub fn cancel(&self) {
        self.0.cancel();
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn progress(&self) -> u8 {
        self.0.progress()
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn submodule_failure(&self) -> Option<String> {
        self.0.submodule_failure()
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn skip_submodule(&self) {
        self.0.skip_submodule();
    }

    pub async fn run(
        &self,
        parent: String,
        folder: String,
        specs: RepositoryRefInput,
        submodules: bool,
        reuse_existing: bool,
    ) -> anyhow::Result<String> {
        core()?.project_config().clone_specs_repository(
            parent, folder, specs.into(), submodules, reuse_existing, self.0.clone(),
        ).await.map_err(project_error)
    }
}

pub async fn inspect_clone_destination(
    parent: String,
    folder: String,
    specs: RepositoryRefInput,
) -> anyhow::Result<Option<String>> {
    let destination = core()?.project_config()
        .inspect_clone_destination(parent, folder, specs.into()).await.map_err(project_error)?;
    Ok(match destination {
        pc::CloneDestination::Available => None,
        pc::CloneDestination::ExistingClone(path) => Some(path),
    })
}

pub async fn last_clone_parent() -> anyhow::Result<Option<String>> {
    core()?.project_config().last_clone_parent().map_err(project_error)
}

pub fn preview_local_submodules(path: String) -> anyhow::Result<Vec<RecognizedSubmoduleView>> {
    core()?.project_config().preview_local_submodules(&path)
        .map(|modules| modules.into_iter().map(Into::into).collect())
        .map_err(project_error)
}

pub async fn list_known_projects() -> anyhow::Result<KnownProjectsView> {
    static TITLES_BACKFILL_STARTED: AtomicBool = AtomicBool::new(false);

    let app = core()?;
    let view = app
        .project_config()
        .list_known_projects()
        .map_err(project_error)?;
    if !TITLES_BACKFILL_STARTED.swap(true, Ordering::Relaxed) {
        tokio::spawn(async move {
            let projects = match app.project_config().projects_with_github_node() {
                Ok(projects) => projects,
                Err(error) => {
                    eprintln!("No se pudieron consultar los proyectos con nodo de GitHub: {error}");
                    return;
                }
            };
            for (id, node_id) in projects {
                match tokio::time::timeout(
                    Duration::from_secs(10),
                    app.project_query().get_project("", &node_id),
                )
                .await
                {
                    Ok(Ok(project)) => {
                        if let Err(error) = app.project_config().store_display_name(&id, &project.title) {
                            eprintln!("No se pudo guardar el título del proyecto {id}: {error}");
                        }
                    }
                    Ok(Err(error)) => eprintln!("No se pudo obtener el título del proyecto {id}: {error}"),
                    Err(error) => eprintln!("Se agotó el tiempo para obtener el título del proyecto {id}: {error}"),
                }
            }
        });
    }
    Ok(KnownProjectsView {
        projects: view.projects.into_iter().map(Into::into).collect(),
        active_project_id: view.active_project_id,
    })
}

pub async fn remove_known_project(project_id: String) -> anyhow::Result<()> {
    core()?
        .project_config()
        .remove_known_project(&project_id)
        .map_err(project_error)
}

pub async fn switch_active_project(project_id: String) -> anyhow::Result<ProjectConfigView> {
    core()?
        .project_config()
        .switch_active_project(&project_id)
        .await
        .map(Into::into)
        .map_err(project_error)
}

pub async fn load_project_configuration(
    project_id: String,
) -> anyhow::Result<LoadProjectConfigurationView> {
    let view = core()?
        .project_config()
        .load_project_configuration(&project_id)
        .await
        .map_err(project_error)?;
    Ok(LoadProjectConfigurationView {
        config: view.config.map(Into::into),
        compatibility: view.compatibility.into(),
        current_schema_version: view.current_schema_version,
    })
}

pub async fn list_admin_repositories(
    search: Option<String>,
) -> anyhow::Result<AdminRepositoriesView> {
    let view = core()?
        .project_config()
        .list_admin_repositories(search.as_deref())
        .await
        .map_err(project_error)?;
    Ok(AdminRepositoriesView {
        repositories: view
            .repositories
            .into_iter()
            .map(|repo| AdminRepoView {
                repository: repo.repository.into(),
                linked_as: repo.linked_as.map(Into::into),
            })
            .collect(),
    })
}

pub async fn link_repository(
    role: RepositoryRole,
    repository: RepositoryRefInput,
) -> anyhow::Result<ProjectConfigView> {
    core()?
        .project_config()
        .link_repository(role.into(), repository.into())
        .await
        .map(Into::into)
        .map_err(project_error)
}

pub async fn create_and_link_repository(
    input: CreateRepositoryInput,
) -> anyhow::Result<ProjectConfigView> {
    core()?
        .project_config()
        .create_and_link_repository(input.into())
        .await
        .map(Into::into)
        .map_err(project_error)
}

pub async fn inspect_local_repository(local_path: String) -> anyhow::Result<LocalRepositoryView> {
    let view = core()?
        .project_config()
        .inspect_local_repository(&local_path)
        .map_err(project_error)?;
    Ok(LocalRepositoryView {
        is_git_repo: view.is_git_repo,
        has_remote: view.has_remote,
        remote_owner: view.remote_owner,
        remote_name: view.remote_name,
        suggested_name: view.suggested_name,
    })
}

pub async fn link_local_repository(
    role: RepositoryRole,
    local_path: String,
) -> anyhow::Result<ProjectConfigView> {
    core()?
        .project_config()
        .link_local_repository(role.into(), local_path)
        .await
        .map(Into::into)
        .map_err(project_error)
}

pub async fn publish_and_link_local_repository(
    input: CreateRepositoryInput,
    local_path: String,
) -> anyhow::Result<ProjectConfigView> {
    core()?
        .project_config()
        .publish_and_link_local_repository(pc::PublishLocalRepositoryInput {
            repository: input.into(),
            local_path,
        })
        .await
        .map(Into::into)
        .map_err(project_error)
}

pub async fn replace_linked_repository(
    role: RepositoryRole,
    new_repo: Option<RepositoryRefInput>,
    confirm: bool,
) -> anyhow::Result<ProjectConfigView> {
    core()?
        .project_config()
        .replace_linked_repository(role.into(), new_repo.map(Into::into), confirm)
        .await
        .map(Into::into)
        .map_err(project_error)
}

pub async fn rescan_submodules(project_id: String) -> anyhow::Result<RescanSubmodulesView> {
    let view = core()?
        .project_config()
        .rescan_submodules(&project_id)
        .await
        .map_err(project_error)?;
    Ok(RescanSubmodulesView {
        submodules: view.submodules.into_iter().map(Into::into).collect(),
    })
}

pub async fn get_default_umbrella_workflow() -> anyhow::Result<WorkflowView> {
    let view = core()?.project_config().get_default_umbrella_workflow();
    Ok(WorkflowView {
        statuses: view.statuses.into_iter().map(Into::into).collect(),
    })
}

pub async fn save_workflow(
    project_id: String,
    statuses: Vec<WorkflowStatusInput>,
) -> anyhow::Result<ProjectConfigView> {
    let statuses = statuses
        .into_iter()
        .map(|status| pc::WorkflowStatusInput {
            name: status.name,
            color_hex: status.color_hex,
        })
        .collect();
    core()?
        .project_config()
        .save_workflow(&project_id, statuses)
        .await
        .map(Into::into)
        .map_err(project_error)
}

pub async fn link_submodule_as_vault(
    project_id: String,
    repository: RepositoryRefInput,
) -> anyhow::Result<ProjectConfigView> {
    core()?
        .project_config()
        .link_submodule_as_vault(&project_id, repository.into())
        .await
        .map(Into::into)
        .map_err(project_error)
}

pub async fn save_configuration(
    project_id: String,
    draft: ConfigurationDraft,
) -> anyhow::Result<ProjectConfigView> {
    let vault_repository = draft.vault_repository.map(repository_ref).transpose()?;
    core()?
        .project_config()
        .save_configuration(
            &project_id,
            pc::ConfigurationDraft {
                vault_repository,
                submodules: draft
                    .submodules
                    .into_iter()
                    .map(|module| pc::RecognizedSubmoduleView {
                        name: module.name,
                        path: module.path,
                        url: module.url,
                    })
                    .collect(),
                workflow: draft
                    .workflow
                    .into_iter()
                    .map(|status| pc::WorkflowStatusInput {
                        name: status.name,
                        color_hex: status.color_hex,
                    })
                    .collect(),
            },
        )
        .await
        .map(Into::into)
        .map_err(project_error)
}

fn repository_ref(repo: RepositoryRefView) -> anyhow::Result<pc::RepositoryRefView> {
    let origin = match repo.origin.as_str() {
        "existingRemote" => pc::RepositoryOrigin::ExistingRemote,
        "createdRemote" => pc::RepositoryOrigin::CreatedRemote,
        "publishedFromLocal" => pc::RepositoryOrigin::PublishedFromLocal,
        _ => return Err(project_error(pc::ProjectConfigError::InvalidRepository)),
    };
    Ok(pc::RepositoryRefView {
        provider: repo.provider,
        owner: repo.owner,
        name: repo.name,
        visibility: if repo.private {
            pc::RepositoryVisibility::Private
        } else {
            pc::RepositoryVisibility::Public
        },
        origin,
    })
}
