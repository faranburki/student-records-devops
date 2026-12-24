const REG_NO = /^[A-Z]{2}\d{2}-[A-Z]{3}-\d{3}$/;

export function validateStudent(body) {
  const student = {
    regNo: String(body?.regNo ?? "").trim().toUpperCase(),
    name: String(body?.name ?? "").trim(),
    department: String(body?.department ?? "").trim(),
    semester: Number(body?.semester),
  };

  if (!REG_NO.test(student.regNo)) {
    return { error: "Registration number must look like FA23-BCS-001" };
  }
  if (student.name.length < 2 || student.name.length > 80) {
    return { error: "Name must be 2 to 80 characters" };
  }
  if (student.department.length < 2 || student.department.length > 60) {
    return { error: "Department must be 2 to 60 characters" };
  }
  if (!Number.isInteger(student.semester) || student.semester < 1 || student.semester > 12) {
    return { error: "Semester must be a number from 1 to 12" };
  }
  return { student };
}
