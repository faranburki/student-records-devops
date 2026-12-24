import re

from conftest import log_in
from playwright.sync_api import expect


def row(page, reg_no):
    return page.get_by_role("row").filter(has_text=reg_no)


def test_login_page_opens(page):
    expect(page).to_have_title("Student Records")
    expect(page.get_by_role("button", name="Log in")).to_be_visible()


def test_wrong_password_is_rejected(page):
    log_in(page, password="not-the-password")
    expect(page.get_by_role("alert")).to_have_text("Wrong username or password")


def test_login_and_logout(students_page):
    expect(students_page.get_by_role("heading", name=re.compile("Students"))).to_be_visible()
    students_page.get_by_role("button", name="Log out").click()
    expect(students_page.get_by_role("button", name="Log in")).to_be_visible()


def test_added_student_shows_in_list(students_page, add_student):
    reg_no = add_student("Ayesha Malik", "Software Engineering")
    expect(row(students_page, reg_no)).to_contain_text("Ayesha Malik")
    expect(row(students_page, reg_no)).to_contain_text("Software Engineering")


def test_student_is_saved_in_database(students_page, add_student):
    reg_no = add_student("Bilal Ahmed")
    expect(row(students_page, reg_no)).to_be_visible()
    students_page.reload()
    expect(row(students_page, reg_no)).to_contain_text("Bilal Ahmed")


def test_duplicate_registration_number_is_rejected(students_page, add_student):
    reg_no = add_student("Hina Shah")
    expect(row(students_page, reg_no)).to_be_visible()
    add_student("Someone Else", reg_no=reg_no)
    expect(students_page.get_by_role("alert")).to_contain_text("already in the list")


def test_search_finds_only_matching_students(students_page, add_student):
    wanted = add_student("Zainab Search")
    expect(row(students_page, wanted)).to_be_visible()
    other = add_student("Omar Other")
    expect(row(students_page, other)).to_be_visible()
    students_page.get_by_label("Search students").fill("Zainab")
    expect(row(students_page, other)).to_have_count(0)
    expect(row(students_page, wanted)).to_be_visible()
    students_page.get_by_label("Search students").fill("")
    expect(row(students_page, other)).to_be_visible()


def test_deleted_student_leaves_list(students_page, add_student):
    reg_no = add_student("Usman Delete")
    students_page.get_by_role("button", name=f"Delete {reg_no}").click()
    expect(row(students_page, reg_no)).to_have_count(0)
