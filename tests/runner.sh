#!/bin/sh
# shellcheck disable=SC2003,SC2006,SC2016,SC2317,SC2329
#
# Regression tests for the ushunit runner itself. Each test writes a fixture
# test file into a private directory, runs a child ushunit process against it
# and checks the TAP output and the exit code of that child process.
#
# The child process is started with the shell given in USHUNIT_TEST_SHELL
# (e.g. USHUNIT_TEST_SHELL="bash --posix"), or with the script shebang
# (/bin/sh) when it is not set, so the whole runner can be tested on any shell:
#   USHUNIT_TEST_SHELL="ksh" ksh ./ushunit tests/runner.sh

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
  # an empty unquoted expansion in command position runs a "" command on
  # old ash shells (NetBSD 6, FreeBSD 8), so only use it when it is set
  if [ -n "${USHUNIT_TEST_SHELL:-}" ]; then
    # USHUNIT_TEST_SHELL is split on purpose (e.g. "bash --posix")
    # shellcheck disable=SC2086
    __rn_out=`cd "${__rn_dir}" && ${USHUNIT_TEST_SHELL} "${__rn_bin}" "$@" 2>&1`
  else
    __rn_out=`cd "${__rn_dir}" && "${__rn_bin}" "$@" 2>&1`
  fi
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

test_failure_messages_format()
{
  _rn_fixture f.sh \
    'test_a() {' \
    '  assertEquals "m" a b' \
    '  assertNotEquals "m" a a' \
    '  assertTrue "m" false' \
    '  assertFalse "m" true' \
    '  assertNull "m" x' \
    '  assertNotNull "m" ""' \
    '  assertContains "m" abc z' \
    '  assertNotContains "m" true abc "^a"' \
    '  assertFileContains "m" true ./f.sh "^no_such_line$"' \
    '  assertFileNotContains "m" ./f.sh "test_a"' \
    '  assertFileExists "m" /nonexistent/ushunit' \
    '  assertFileNotExists "m" ./f.sh' \
    '  assertDirectoryExists "m" /nonexistent/ushunit' \
    '  assertDirectoryNotExists "m" .' \
    '}'
  _rn_run ./f.sh
  assertEquals 1 "${__rn_rc}"
  assertContains "${__rn_out}" "  # Failed assertEquals: m: expected [a], but got [b]"
  assertContains "${__rn_out}" "  # Failed assertNotEquals: m: expected not [a]"
  assertContains "${__rn_out}" "  # Failed assertTrue: m: condition [false] expected to evaluate as true, but evaluated as false"
  assertContains "${__rn_out}" "  # Failed assertFalse: m: condition [true] expected to evaluate as false, but evaluated as true"
  assertContains "${__rn_out}" "  # Failed assertNull: m: expected empty string, but got [x]"
  assertContains "${__rn_out}" "  # Failed assertNotNull: m: expected not empty string, but got []"
  assertContains "${__rn_out}" "  # Failed assertContains: m: expected [abc] to contain [z]"
  assertContains "${__rn_out}" "  # Failed assertNotContains: m: expected [abc] to not contain [^a]"
  assertContains "${__rn_out}" "  # Failed assertFileContains: m: expected [./f.sh] to contain [^no_such_line$]"
  assertContains "${__rn_out}" "  # Failed assertFileNotContains: m: expected [./f.sh] to not contain [test_a]"
  assertContains "${__rn_out}" "  # Failed assertFileExists: m: expected [/nonexistent/ushunit] to exist"
  assertContains "${__rn_out}" "  # Failed assertFileNotExists: m: expected [./f.sh] to not exist"
  assertContains "${__rn_out}" "  # Failed assertDirectoryExists: m: expected [/nonexistent/ushunit] to exist"
  assertContains "${__rn_out}" "  # Failed assertDirectoryNotExists: m: expected [.] to not exist"
  assertContains "${__rn_out}" "Failed: 1 (14 asserts)"
}

test_fatal_errors_go_to_stderr()
{
  if [ -n "${USHUNIT_TEST_SHELL:-}" ]; then
    # shellcheck disable=SC2086
    __rn_stdout=`cd "${__rn_dir}" && ${USHUNIT_TEST_SHELL} "${__rn_bin}" ./missing.sh 2>/dev/null`
  else
    __rn_stdout=`cd "${__rn_dir}" && "${__rn_bin}" ./missing.sh 2>/dev/null`
  fi
  assertNull "${__rn_stdout}"
}

test_fatal_error_inside_test_is_shown()
{
  _rn_fixture f.sh \
    'test_a() { assertEquals a; }'
  _rn_run ./f.sh
  assertEquals 2 "${__rn_rc}"
  assertContains "${__rn_out}" "assertEquals() requires"
  assertContains "${__rn_out}" "not ok 1 - test_a"
}

test_debug_log_keeps_test_output_and_asserts()
{
  mkdir "${__rn_dir}/tmp"
  _rn_fixture f.sh \
    'test_a() { echo "hello from test"; assertNull ""; assertEquals a a; }'
  _rn_run --debug -t "${__rn_dir}/tmp" ./f.sh
  assertEquals 0 "${__rn_rc}"
  for __rn_log in "${__rn_dir}"/tmp/ushunit.*/debug.log; do :; done
  assertFileContains "${__rn_log}" "hello from test"
  assertFileContains "${__rn_log}" "assertEquals"
  assertFileContains "${__rn_log}" "assertNull"
}

test_test_numbers_continue_across_files()
{
  _rn_fixture p.sh \
    'test_p1() { assertEquals a a; }' \
    'test_p2() { skipTest; }'
  _rn_fixture q.sh \
    'test_q1() { assertEquals a b; }'
  _rn_run ./p.sh ./q.sh
  assertContains "${__rn_out}" "not ok 3 - test_q1"
  assertContains "${__rn_out}" "# Ran 3 tests (2 asserts). Passed: 1 (1 asserts). Failed: 1 (1 asserts). Skipped: 1."
}

test_hooks_are_called_in_order()
{
  _rn_fixture f.sh \
    'oneTimeSetUp() { echo oneTimeSetUp >>./order; }' \
    'setUp() { echo setUp >>./order; }' \
    'tearDown() { echo tearDown >>./order; }' \
    'oneTimeTearDown() { echo oneTimeTearDown >>./order; }' \
    'test_a() { echo test_a >>./order; assertEquals a b; }' \
    'test_b() { echo test_b >>./order; }'
  _rn_run ./f.sh
  assertEquals 1 "${__rn_rc}"
  # (no 'tr' here: it is missing on ESXi and old BusyBox devices)
  __rn_order=`cat "${__rn_dir}/order"`
  # tearDown is called even if the test failed
  assertEquals "oneTimeSetUp
setUp
test_a
tearDown
setUp
test_b
tearDown
oneTimeTearDown" "${__rn_order}"
}

test_hooks_are_reset_between_files()
{
  _rn_fixture p.sh \
    'setUp() { echo "setUp p" >>./order; }' \
    'test_p() { :; }'
  _rn_fixture q.sh \
    'test_q() { :; }'
  _rn_run ./p.sh ./q.sh
  assertEquals 0 "${__rn_rc}"
  __rn_lines=`grep -c . "${__rn_dir}/order"`
  assertEquals 1 "${__rn_lines}"
}

test_functions_leak_between_files_without_isolation()
{
  _rn_fixture p.sh \
    'oneTimeSetUp() { date() { echo stub; }; }' \
    'test_p() { :; }'
  _rn_fixture q.sh \
    'test_q() { assertEquals stub "`date`"; }'
  _rn_run ./p.sh ./q.sh
  assertEquals 0 "${__rn_rc}"
}

test_isolation_prevents_leak_between_files()
{
  _rn_fixture p.sh \
    'oneTimeSetUp() { date() { echo stub; }; }' \
    'test_p() { :; }'
  _rn_fixture q.sh \
    'test_q() { assertNotEquals stub "`date`"; }'
  _rn_run -i ./p.sh ./q.sh
  assertEquals 0 "${__rn_rc}"
}

test_wrong_number_of_arguments_is_fatal()
{
  for __rn_assert in assertEquals assertNotEquals assertTrue assertFalse \
    assertNull assertNotNull assertContains assertNotContains \
    assertFileContains assertFileNotContains assertFileExists \
    assertFileNotExists assertDirectoryExists assertDirectoryNotExists; do
    printf "test_a() { %s; }\n" "${__rn_assert}" >"${__rn_dir}/f.sh"
    _rn_run ./f.sh
    assertEquals "${__rn_assert}" 2 "${__rn_rc}"
    assertContains "${__rn_assert}" "${__rn_out}" "${__rn_assert}() requires"
  done
}

test_test_output_is_not_part_of_tap_stream()
{
  _rn_fixture f.sh \
    'test_a() { echo "stdout from test"; echo "stderr from test" >&2; assertEquals a a; }'
  _rn_run ./f.sh
  assertEquals 0 "${__rn_rc}"
  assertNotContains "${__rn_out}" "from test"
}

test_filter_without_match_runs_no_tests()
{
  _rn_fixture f.sh \
    'test_a() { assertEquals a a; }'
  _rn_run -f nomatch ./f.sh
  assertEquals 0 "${__rn_rc}"
  assertContains "${__rn_out}" "1..0"
}

test_tap_plan_counts_all_files()
{
  _rn_fixture p.sh \
    'test_p1() { :; }' \
    'test_p2() { :; }'
  _rn_fixture q.sh \
    'test_q1() { :; }'
  _rn_run ./p.sh ./q.sh
  assertEquals 0 "${__rn_rc}"
  assertContains "${__rn_out}" "1..3"
  assertContains "${__rn_out}" "ok 3 - test_q1"
}

test_missing_test_file_is_fatal()
{
  _rn_run ./missing.sh
  assertEquals 2 "${__rn_rc}"
  assertContains "${__rn_out}" "no such file or directory"
}

test_no_test_file_shows_usage()
{
  _rn_run
  assertEquals 1 "${__rn_rc}"
  assertContains "${__rn_out}" "Usage:"
}

test_version_option()
{
  _rn_run --version
  assertEquals 0 "${__rn_rc}"
  assertContains true "${__rn_out}" "^ushunit [0-9]+[.][0-9]+[.][0-9]+$"
}

test_runner_avoids_syntax_missing_in_bourne_shell()
{
  # the old Bourne shell (e.g. Solaris 10 /bin/sh) has no pipeline negation
  # ("if ! cmd"), no "trap - SIGNAL", no $(...) and no $((...)); CI has no
  # such shell, so check the source instead
  __rn_bad=`grep -n -E '(^|[;&|({[:space:]])(if|while|until|&&|\|\|)[[:space:]]+![[:space:]]|^[[:space:]]*![[:space:]]|trap[[:space:]]+-[[:space:]]|\\$\\(' "${__rn_bin}" \
    | grep -v -E '^[0-9]+:[[:space:]]*#'`
  assertNull "${__rn_bad}"
}

test_runner_traps_use_signal_numbers()
{
  # the AIX Bourne shell (/usr/bin/bsh) only accepts signal numbers in
  # "trap" ("EXIT: bad number"); CI has no such shell, so check the source
  __rn_bad=`grep -n -E 'trap[[:space:]].*[[:space:]](EXIT|HUP|INT|QUIT|TERM)([[:space:]]|$)' "${__rn_bin}" \
    | grep -v -E '^[0-9]+:[[:space:]]*#'`
  assertNull "${__rn_bad}"
}

test_tab_indented_tests_are_discovered()
{
  __rn_tab=`printf '\t'`
  _rn_fixture f.sh \
    "${__rn_tab}test_tab() { assertEquals a a; }" \
    "  ${__rn_tab}test_mixed${__rn_tab}() { assertEquals a a; }"
  _rn_run ./f.sh
  assertEquals 0 "${__rn_rc}"
  assertContains "${__rn_out}" "1..2"
  assertContains "${__rn_out}" "ok 1 - test_tab"
  assertContains "${__rn_out}" "ok 2 - test_mixed"
}

test_duplicate_test_definitions_run_once()
{
  # the file is sourced, so the last definition is the one that runs
  _rn_fixture f.sh \
    'test_dup() { assertEquals a b; }' \
    'test_other() { assertEquals a a; }' \
    'test_dup() { assertEquals a a; }'
  _rn_run ./f.sh
  assertEquals 0 "${__rn_rc}"
  assertContains "${__rn_out}" "1..2"
  assertContains "${__rn_out}" "ok 1 - test_dup"
  assertContains "${__rn_out}" "ok 2 - test_other"
}
