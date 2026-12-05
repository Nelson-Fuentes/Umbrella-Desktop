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

pub async fn active_board(umbrella_project_id: Option<String>) -> anyhow::Result<Option<String>> {
    core()?
        .project_query()
        .active_board(umbrella_project_id.as_deref().unwrap_or_default())
        .await
        .map_err(|error| anyhow::anyhow!("{}", error.code))
}

pub async fn set_active_board(
    umbrella_project_id: Option<String>,
    project_node_id: String,
) -> anyhow::Result<()> {
    core()?
        .project_query()
        .set_active_board(umbrella_project_id.as_deref().unwrap_or_default(), &project_node_id)
        .await
        .map_err(|error| anyhow::anyhow!("{}", error.code))
}

pub async fn get_project(
    umbrella_project_id: Option<String>,
    project_id: String,
) -> anyhow::Result<ProjectView> {
    core()?
        .project_query()
        .get_project(
            umbrella_project_id.as_deref().unwrap_or_default(),
            &project_id,
        )
        .await
        .map(ProjectView::from)
        .map_err(|error| anyhow::anyhow!("{}", error.code))
}

pub async fn list_projects(
    umbrella_project_id: Option<String>,
    group: String,
    cursor: Option<String>,
    search_term: Option<String>,
) -> anyhow::Result<ProjectPageView> {
    core()?
        .project_query()
        .list_projects(
            umbrella_project_id.as_deref().unwrap_or_default(),
            &group,
            cursor.as_deref(),
            search_term.as_deref(),
        )
        .await
        .map(ProjectPageView::from)
        .map_err(|error| anyhow::anyhow!("{}", error.code))
}

pub async fn list_project_groups(
    umbrella_project_id: Option<String>,
) -> anyhow::Result<Vec<ProjectGroupView>> {
    let groups = core()?
        .project_query()
        .list_project_groups(umbrella_project_id.as_deref().unwrap_or_default())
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
    umbrella_project_id: Option<String>,
    project_node_id: String,
) -> anyhow::Result<ProjectView> {
    let project = core()?
        .project_query()
        .preview_add_project(
            umbrella_project_id.as_deref().unwrap_or_default(),
            &project_node_id,
        )
        .await
        .map_err(|error| anyhow::anyhow!("{}", error.code))?;

    Ok(project.into())
}

pub async fn add_project(
    umbrella_project_id: Option<String>,
    project_node_id: String,
) -> anyhow::Result<ProjectView> {
    core()?
        .project_query()
        .add_project(
            umbrella_project_id.as_deref().unwrap_or_default(),
            &project_node_id,
        )
        .await
        .map(ProjectView::from)
        .map_err(|error| anyhow::anyhow!("{}", error.code))
}

pub async fn create_project(
    umbrella_project_id: Option<String>,
    title: String,
    owner: String,
) -> anyhow::Result<ProjectView> {
    core()?
        .project_query()
        .create_project(
            umbrella_project_id.as_deref().unwrap_or_default(),
            &title,
            &owner,
        )
        .await
        .map(ProjectView::from)
        .map_err(|error| anyhow::anyhow!("{}", error.code))
}

pub async fn remove_project(
    umbrella_project_id: Option<String>,
    project_node_id: String,
) -> anyhow::Result<ProjectView> {
    core()?
        .project_query()
        .remove_project(
            umbrella_project_id.as_deref().unwrap_or_default(),
            &project_node_id,
        )
        .await
        .map(ProjectView::from)
        .map_err(|error| anyhow::anyhow!("{}", error.code))
}
