#!/bin/sh
# shellcheck disable=SC2317,SC2329

oneTimeSetUp()
{
  echo "test message" >"${USHUNIT_TEMP_DIR}/file-exists"

  # stub
  date()
  {
    printf %b "1234567890"
  }
}

test_assertEquals()
{
  assertEquals 1 1
  assertEquals "ushunit" "ushunit"
  assertEquals "custom message" 1 1
}

test_assertNotEquals()
{
  assertNotEquals 1 2
  assertNotEquals "ushunit" "ushunittest"
  assertNotEquals "custom message" 1 2
}

test_assertTrue()
{
  assertTrue true
  assertTrue "custom message" true
}

test_assertFalse()
{
  assertFalse false
  assertFalse "custom message" false
}

test_assertNull()
{
  assertNull ""
  assertNull "custom message" ""
}

test_assertNotNull()
{
  assertNotNull "1"
  assertNotNull "custom message" "1"
}

test_assertContains()
{
  assertContains "this is a message" "is a messa"
  assertContains "custom message" "this is a message" "messa"
  assertContains true "this is a message" "^this"
  assertContains "custom message" true "this is a message" "^this"
  assertContains "custom message" false "this is a message" "this"
}

test_assertNotContains()
{
  assertNotContains "this is a message" "test"
  assertNotContains "custom message" "this is a message" "test"
  assertNotContains true "this is a message" "^the"
  assertNotContains "custom message" true "this is a message" "^thes"
  assertNotContains "custom message" false "this is a message" "test"
}

test_assertFileContains()
{
  assertFileContains "${USHUNIT_TEMP_DIR}/file-exists" "test message"
  assertFileContains "custom message" "${USHUNIT_TEMP_DIR}/file-exists" "test message"
  assertFileContains true "${USHUNIT_TEMP_DIR}/file-exists" "^test"
  assertFileContains "custom message" true "${USHUNIT_TEMP_DIR}/file-exists" "^test"
  assertFileContains "custom message" false "${USHUNIT_TEMP_DIR}/file-exists" "test"
}

test_assertFileNotContains()
{
  assertFileNotContains "${USHUNIT_TEMP_DIR}/file-exists" "non-existing message"
  assertFileNotContains "custom message" "${USHUNIT_TEMP_DIR}/file-exists" "non-existing message"
  assertFileNotContains true "${USHUNIT_TEMP_DIR}/file-exists" "^non-existing"
  assertFileNotContains "custom message" true "${USHUNIT_TEMP_DIR}/file-exists" "^non-existing"
  assertFileNotContains "custom message" false "${USHUNIT_TEMP_DIR}/file-exists" "non-existing"
}

test_assertFileExists()
{
  assertFileExists "${USHUNIT_TEMP_DIR}/file-exists"
  assertFileExists "custom message" "${USHUNIT_TEMP_DIR}/file-exists"
}

test_assertFileNotExists()
{
  assertFileNotExists "${USHUNIT_TEMP_DIR}/file-not-exists"
  assertFileNotExists "custom message" "${USHUNIT_TEMP_DIR}/file-not-exists"
}

test_assertDirectoryExists()
{
  assertDirectoryExists "${USHUNIT_TEMP_DIR}"
  assertDirectoryExists "custom message" "${USHUNIT_TEMP_DIR}"
}

test_assertDirectoryNotExists()
{
  assertDirectoryNotExists "${USHUNIT_TEMP_DIR}/directory-not-exists"
  assertDirectoryNotExists "custom message" "${USHUNIT_TEMP_DIR}/directory-not-exists"
}

test_assertContains_content_starting_with_dash()
{
  assertContains "a -x b" "-x"
  assertNotContains "a b" "-x"
}

test_assertContains_container_with_echo_special_chars()
{
  assertContains "-n" "-n"
  assertContains 'a\cb' 'cb'
}

test_assertFileContains_content_starting_with_dash()
{
  printf "a -x b\n" >"${USHUNIT_TEMP_DIR}/dash-file"
  assertFileContains "${USHUNIT_TEMP_DIR}/dash-file" "-x"
  assertFileNotContains "${USHUNIT_TEMP_DIR}/dash-file" "-y"
}

test_commandExists()
{
  assertTrue "commandExists ls"
  assertFalse "commandExists ushunit_nonexistent_command"
}

test_commandExists_does_not_evaluate_argument()
{
  commandExists "ls; touch ${USHUNIT_TEMP_DIR}/injected"
  assertEquals 1 "$?"
  assertFileNotExists "${USHUNIT_TEMP_DIR}/injected"
}

test_assertContains_multiline_content_is_matched_literally()
{
  # grep -F would treat each line of the content as an alternative pattern
  assertFalse 'assertContains "abc" "a
z"'
  assertTrue 'assertNotContains "abc" "a
z"'
  assertContains "x
abc
y" "abc
y"
}
