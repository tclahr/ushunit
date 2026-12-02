#!/bin/sh
# shellcheck disable=SC2003,SC2006,SC2016,SC2317
#
# Regression tests for the ushunit runner itself. Each test writes a fixture
# test file into a private directory, runs a child ushunit process against it
# and checks the TAP output and the exit code of that child process.

oneTimeSetUp()
{
  # test files are sourced by ushunit, so ${0} is the path of the running
  # ushunit script. Resolve it to an absolute path because the child process
  # is started from within the fixture directory.
  __rn_bin_dir=`dirname "${0}"`
  __rn_bin_dir=`cd "${__rn_bin_dir}" && pwd`
  __rn_bin_name=`basename "${0}"`
  __rn_bin="${__rn_bin_dir}/${__rn_bin_name}"
}

setUp()
{
  __rn_dir="${USHUNIT_TEMP_DIR}/runner"
  rm -rf "${__rn_dir}"
  mkdir "${__rn_dir}"
}

tearDown()
{
  rm -rf "${__rn_dir}"
}

# Write a fixture test file into the fixture directory, one line per argument.
# Lines are generated with printf on purpose: ushunit discovers tests by
# scanning the file text, so fixture functions written literally (e.g. in a
# heredoc) would be picked up as tests of this file.
_rn_fixture()
{
  __rn_fixture_file="${__rn_dir}/${1}"
  shift
  printf "%s\n" "$@" >"${__rn_fixture_file}"
}

# Run a child ushunit process from within the fixture directory.
# Sets __rn_out (stdout + stderr) and __rn_rc (exit code).
_rn_run()
{
  __rn_out=`cd "${__rn_dir}" && "${__rn_bin}" "$@" 2>&1`
  __rn_rc=$?
}

test_failed_test_is_reported_as_not_ok()
{
  _rn_fixture f.sh \
    'test_a() { assertEquals a b; }'
  _rn_run ./f.sh
  assertEquals 1 "${__rn_rc}"
  assertContains "${__rn_out}" "not ok 1 - test_a"
}

test_unset_variable_in_test_does_not_abort_run()
{
  _rn_fixture f.sh \
    'test_a() { echo "${USHUNIT_UNDEFINED_VARIABLE}"; assertEquals a a; }' \
    'test_b() { assertEquals a a; }'
  _rn_run ./f.sh
  assertEquals 0 "${__rn_rc}"
  assertContains "${__rn_out}" "ok 2 - test_b"
}

test_exit_in_test_fails_run()
{
  _rn_fixture f.sh \
    'test_a() { assertEquals a b; exit 0; }'
  _rn_run ./f.sh
  assertEquals 2 "${__rn_rc}"
  assertContains "${__rn_out}" "not ok 1 - test_a"
}

test_exit_in_test_fails_run_with_isolation()
{
  _rn_fixture p.sh \
    'test_p1() { assertEquals a a; }' \
    'test_p2() { assertEquals a a; }'
  _rn_fixture x.sh \
    'test_x() { assertEquals a a; exit 1; }'
  _rn_run -i ./p.sh ./x.sh
  assertEquals 2 "${__rn_rc}"
  assertContains "${__rn_out}" "not ok 3 - test_x"
  assertNotContains "${__rn_out}" "Passed: 4"
}

test_relative_path_without_leading_dot_slash()
{
  _rn_fixture f.sh \
    'test_a() { assertEquals a a; }'
  _rn_run f.sh
  assertEquals 0 "${__rn_rc}"
  assertContains "${__rn_out}" "ok 1 - test_a"
}

test_filter_matches_part_of_test_name()
{
  _rn_fixture f.sh \
    'test_a_success() { assertEquals a a; }' \
    'test_b_fail() { assertEquals a b; }'
  _rn_run -f success ./f.sh
  assertEquals 0 "${__rn_rc}"
  assertContains "${__rn_out}" "1..1"
  assertContains "${__rn_out}" "ok 1 - test_a_success"
}

test_filter_ignores_non_test_functions()
{
  _rn_fixture f.sh \
    'setUp() { :; }' \
    'test_a() { assertEquals a a; }'
  _rn_run -f '.*' ./f.sh
  assertEquals 0 "${__rn_rc}"
  assertContains "${__rn_out}" "1..1"
  assertNotContains "${__rn_out}" "setUp"
}

test_invalid_filter_is_rejected()
{
  _rn_fixture f.sh \
    'test_a() { assertEquals a a; }'
  _rn_run -f '(' ./f.sh
  assertEquals 2 "${__rn_rc}"
}

test_file_not_contains_fails_on_missing_file()
{
  _rn_fixture f.sh \
    'test_a() { assertFileNotContains /nonexistent/ushunit/file "x"; }'
  _rn_run ./f.sh
  assertEquals 1 "${__rn_rc}"
  assertContains "${__rn_out}" "not ok 1 - test_a"
}

test_file_contains_fails_on_missing_file()
{
  _rn_fixture f.sh \
    'test_a() { assertFileContains /nonexistent/ushunit/file "x"; }'
  _rn_run ./f.sh
  assertEquals 1 "${__rn_rc}"
  assertContains "${__rn_out}" "cannot be read"
}

test_overwritten_temp_dir_variable_is_not_removed()
{
  mkdir "${__rn_dir}/victim_ushunit"
  : >"${__rn_dir}/victim_ushunit/keep"
  _rn_fixture f.sh \
    "test_a() { USHUNIT_TEMP_DIR=\"${__rn_dir}/victim_ushunit\"; assertEquals a a; }"
  _rn_run ./f.sh
  assertEquals 0 "${__rn_rc}"
  assertFileExists "${__rn_dir}/victim_ushunit/keep"
}

test_temp_dir_is_removed_after_fatal_error()
{
  mkdir "${__rn_dir}/tmp"
  _rn_fixture f.sh \
    'setUp() { return 1; }' \
    'test_a() { assertEquals a a; }'
  _rn_run -t "${__rn_dir}/tmp" ./f.sh
  assertEquals 2 "${__rn_rc}"
  __rn_left=`ls "${__rn_dir}/tmp"`
  assertNull "${__rn_left}"
}

test_nonzero_return_fails_test()
{
  _rn_fixture f.sh \
    'test_a() { return 3; }'
  _rn_run ./f.sh
  assertEquals 1 "${__rn_rc}"
  assertContains "${__rn_out}" "not ok 1 - test_a"
  assertContains "${__rn_out}" "returned non-zero exit code [3]"
}

test_failed_assert_as_last_command_is_reported_once()
{
  _rn_fixture f.sh \
    'test_a() { assertEquals a b; }'
  _rn_run ./f.sh
  assertEquals 1 "${__rn_rc}"
  assertNotContains "${__rn_out}" "returned non-zero exit code"
}

test_skipped_test_is_not_failed_by_return_code()
{
  _rn_fixture f.sh \
    'test_a() { skipTest "not here"; return 1; }'
  _rn_run ./f.sh
  assertEquals 0 "${__rn_rc}"
  assertContains "${__rn_out}" "ok 1 - test_a # Skipped: not here"
}

test_multiline_failure_message_keeps_tap_format()
{
  _rn_fixture f.sh \
    'test_a() { assertEquals "a' \
    'b" "c"; }'
  _rn_run ./f.sh
  assertEquals 1 "${__rn_rc}"
  __rn_bad_lines=`printf "%s\n" "${__rn_out}" | grep -v -E '^(ok |not ok |1\.\.|# |  # )'`
  assertNull "${__rn_bad_lines}"
}

test_invalid_regex_fails_string_assert()
{
  _rn_fixture f.sh \
    'test_a() { assertNotContains true "abc" "("; }'
  _rn_run ./f.sh
  assertEquals 1 "${__rn_rc}"
  assertContains "${__rn_out}" "not ok 1 - test_a"
}

test_invalid_regex_fails_file_assert()
{
  _rn_fixture f.sh \
    'test_a() { assertFileNotContains true ./f.sh "("; }'
  _rn_run ./f.sh
  assertEquals 1 "${__rn_rc}"
  assertContains "${__rn_out}" "not ok 1 - test_a"
}

test_regex_argument_must_be_boolean()
{
  _rn_fixture f.sh \
    'test_a() { assertContains "msg" "touch injected" "abc" "b"; }'
  _rn_run ./f.sh
  assertEquals 2 "${__rn_rc}"
  assertFileNotExists "${__rn_dir}/injected"
}

test_temp_dir_name_does_not_collide()
{
  mkdir "${__rn_dir}/tmp"
  # pre-create the names a timestamp based temp dir would use
  __rn_now=`command date "+%Y%m%d%H%M%S"`
  mkdir "${__rn_dir}/tmp/ushunit.${__rn_now}"
  __rn_now=`expr "${__rn_now}" + 1`
  mkdir "${__rn_dir}/tmp/ushunit.${__rn_now}"
  _rn_fixture f.sh \
    'test_a() { assertEquals a a; }'
  _rn_run -t "${__rn_dir}/tmp" ./f.sh
  assertEquals 0 "${__rn_rc}"
}

test_relative_temp_dir_survives_cd_in_test()
{
  mkdir "${__rn_dir}/tmp"
  _rn_fixture f.sh \
    'test_a() { cd /; assertTrue "case \"${USHUNIT_TEMP_DIR}\" in /*) true ;; *) false ;; esac"; }' \
    'test_b() { assertEquals a a; }'
  _rn_run -t tmp ./f.sh
  assertEquals 0 "${__rn_rc}"
  assertContains "${__rn_out}" "Passed: 2"
}

test_help_exits_zero()
{
  _rn_run --help
  assertEquals 0 "${__rn_rc}"
}

test_option_error_message_has_no_escape_sequences()
{
  _rn_run -t
  assertEquals 2 "${__rn_rc}"
  assertNotContains "${__rn_out}" '\n'
  _rn_run --invalid-option
  assertEquals 2 "${__rn_rc}"
  assertNotContains "${__rn_out}" "\\"
}
