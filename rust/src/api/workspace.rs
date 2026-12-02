use super::core::core;

pub struct ProjectView {
    pub id: String,
    pub name: String,
    pub description: String,
    pub last_activity: String,
    pub status: String,
    pub node_id: String,
    pub title: String,
    pub owner: String,
    pub number: i32,
    pub visibility: String,
    pub html_url: String,
    pub availability: String,
    pub added_at: Option<String>,
}

pub struct ProjectGroupView {
    pub id: String,
    pub name: String,
    pub projects: Vec<ProjectView>,
}

pub struct ProjectPageView {
    pub items: Vec<ProjectView>,
    pub next_cursor: Option<String>,
    pub has_more: bool,
}

pub struct ConfigItemView {
    pub kind: String,
    pub key: String,
    pub present: bool,
}

pub struct AddProjectPreviewView {
    pub project: ProjectView,
    pub config_items: Vec<ConfigItemView>,
}

impl From<umbrella_core::workspace::ProjectView> for ProjectView {
    fn from(project: umbrella_core::workspace::ProjectView) -> Self {
        Self {
            id: project.id,
            name: project.name,
            description: project.description,
            last_activity: project.last_activity,
            status: project.status,
            node_id: project.node_id,
            title: project.title,
            owner: project.owner,
            number: project.number,
            visibility: project.visibility,
            html_url: project.html_url,
            availability: project.availability,
            added_at: project.added_at,
        }
    }
}

impl From<umbrella_core::workspace::ProjectPageView> for ProjectPageView {
    fn from(page: umbrella_core::workspace::ProjectPageView) -> Self {
        Self {
            items: page.items.into_iter().map(ProjectView::from).collect(),
            next_cursor: page.next_cursor,
            has_more: page.has_more,
        }
    }
}

impl From<umbrella_core::workspace::ConfigItemView> for ConfigItemView {
    fn from(item: umbrella_core::workspace::ConfigItemView) -> Self {
        Self {
            kind: item.kind,
            key: item.key,
            present: item.present,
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

pub async fn list_projects(
    group: String,
    cursor: Option<String>,
    search_term: Option<String>,
) -> anyhow::Result<ProjectPageView> {
    core()?
        .project_query()
        .list_projects(&group, cursor.as_deref(), search_term.as_deref())
        .await
        .map(ProjectPageView::from)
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

pub async fn preview_add_project(
    project_node_id: String,
) -> anyhow::Result<AddProjectPreviewView> {
    let (project, config_items) = core()?
        .project_query()
        .preview_add_project(&project_node_id)
        .await
        .map_err(|error| anyhow::anyhow!("{}", error.code))?;

    Ok(AddProjectPreviewView {
        project: project.into(),
        config_items: config_items.into_iter().map(ConfigItemView::from).collect(),
    })
}

pub async fn add_project(project_node_id: String) -> anyhow::Result<ProjectView> {
    core()?
        .project_query()
        .add_project(&project_node_id)
        .await
        .map(ProjectView::from)
        .map_err(|error| anyhow::anyhow!("{}", error.code))
}

pub async fn create_project(title: String, owner: String) -> anyhow::Result<ProjectView> {
    core()?
        .project_query()
        .create_project(&title, &owner)
        .await
        .map(ProjectView::from)
        .map_err(|error| anyhow::anyhow!("{}", error.code))
}

pub async fn remove_project(project_node_id: String) -> anyhow::Result<ProjectView> {
    core()?
        .project_query()
        .remove_project(&project_node_id)
        .await
        .map(ProjectView::from)
        .map_err(|error| anyhow::anyhow!("{}", error.code))
}
