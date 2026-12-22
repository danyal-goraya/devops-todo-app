"""UI tests for the main user flows: open the app, add a todo, see it in the list."""
import time
from playwright.sync_api import expect


def test_home_page_loads(page, base_url):
    page.goto(base_url)
    expect(page).to_have_title("Todo App")
    expect(page.get_by_role("heading", name="Todos")).to_be_visible()
    expect(page.get_by_role("button", name="Add Todo")).to_be_visible()


def test_add_todo_shows_in_list(page, base_url):
    text = f"Write Jenkinsfile {time.time_ns()}"
    page.goto(base_url)
    page.locator("input[name=value]").fill(text)
    page.get_by_role("button", name="Add Todo").click()
    expect(page.get_by_text(text)).to_be_visible()


def test_todo_is_saved_in_database(page, base_url):
    text = f"Deploy to Kubernetes {time.time_ns()}"
    page.goto(base_url)
    page.locator("input[name=value]").fill(text)
    page.get_by_role("button", name="Add Todo").click()
    expect(page.get_by_text(text)).to_be_visible()
    # Reload: the item must come back from MongoDB through the API
    page.reload()
    expect(page.get_by_text(text)).to_be_visible()


def test_empty_todo_is_not_added(page, base_url):
    page.goto(base_url)
    page.wait_for_load_state("networkidle")
    before = page.locator("li.list-group-item").count()
    page.get_by_role("button", name="Add Todo").click()
    page.wait_for_timeout(500)
    assert page.locator("li.list-group-item").count() == before


def test_api_lists_todos(page, base_url):
    response = page.request.get(base_url + "/api")
    assert response.ok
    body = response.json()
    assert body["success"] is True
    assert isinstance(body["data"], list)
