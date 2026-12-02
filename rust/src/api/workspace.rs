use super::core::core;

pub struct ProjectView {
    pub id: String,
    pub name: String,
    pub description: String,
    pub last_activity: String,
    pub status: String,
}

pub struct ProjectGroupView {
    pub id: String,
    pub name: String,
    pub projects: Vec<ProjectView>,
}

impl From<umbrella_core::workspace::ProjectView> for ProjectView {
    fn from(project: umbrella_core::workspace::ProjectView) -> Self {
        Self {
            id: project.id,
            name: project.name,
            description: project.description,
            last_activity: project.last_activity,
            status: project.status,
        }
    }
}

pub async fn get_project(project_id: String) -> anyhow::Result<ProjectView> {
    core()?
        .project_query()
        .get_project(&project_id)
        .await
        .map(ProjectView::from)
        .map_err(|error| anyhow::anyhow!("{}", error.code))
}

pub async fn list_project_groups() -> anyhow::Result<Vec<ProjectGroupView>> {
    let groups = core()?
        .project_query()
        .list_project_groups()
        .await
        .map_err(|error| anyhow::anyhow!("{}", error.code))?;
    Ok(groups
        .into_iter()
        .map(|group| ProjectGroupView {
            id: group.id,
            name: group.name,
            projects: group.projects.into_iter().map(ProjectView::from).collect(),
        })
        .collect())
}
