# ushunit

ushunit is a [TAP](https://testanything.org/)-compliant free and open source unit testing framework for POSIX-compatible Bourne shell (/bin/sh). It provides a simple way to verify that your scripts behave as expected. It was initially developed to provide a consistent test solution for [UAC](https://github.com/tclahr/uac) (Unix-like Artifacts Collector) tool.

ushunit was inspired by python's [unittest](https://docs.python.org/3/library/unittest.html) and [shUnit2](https://github.com/kward/shunit2).

***

## 💾 Supported Operating Systems

ushunit runs on any Unix-like system (regardless of the processor architecture).

[![AIX](https://img.shields.io/static/v1?label=&message=AIX&color=brightgreen&style=for-the-badge)](#-supported-operating-systems)
[![ESXi](https://img.shields.io/static/v1?label=&message=ESXi&color=blue&style=for-the-badge)](#-supported-operating-systems)
[![FreeBSD](https://img.shields.io/static/v1?label=&message=FreeBSD&color=red&style=for-the-badge)](#-supported-operating-systems)
[![Linux](https://img.shields.io/static/v1?label=&message=Linux&color=lightgray&style=for-the-badge)](#-supported-operating-systems)
[![macOS](https://img.shields.io/static/v1?label=&message=macOS&color=blueviolet&style=for-the-badge)](#-supported-operating-systems)
[![NetBSD](https://img.shields.io/static/v1?label=&message=NetBSD&color=orange&style=for-the-badge)](#-supported-operating-systems)
[![NetScaler](https://img.shields.io/static/v1?label=&message=NetScaler&color=blue&style=for-the-badge)](#-supported-operating-systems)
[![OpenBSD](https://img.shields.io/static/v1?label=&message=OpenBSD&color=yellow&style=for-the-badge)](#-supported-operating-systems)
[![Solaris](https://img.shields.io/static/v1?label=&message=Solaris&color=lightblue&style=for-the-badge)](#-supported-operating-systems)

*Note that ushunit runs on systems like Network Attached Storage (NAS) devices, Network devices such as OpenWrt, and IoT devices.*

***

## 📦 Installation

ushunit is a single shell script with no dependencies other than a Bourne-compatible shell and standard Unix tools (`grep`, `sed`, `expr` and, when available, `mktemp`). Copy the `ushunit` file anywhere and make it executable:

```sh
git clone https://github.com/tclahr/ushunit.git
cd ushunit
./ushunit --version
```

***

## 📄 Concepts

### Test case

A *test case* is the individual unit of testing. It is represented by a shell script that contains a collection of tests. It is used to aggregate tests that should be executed together.

### Test suite

A *test suite* is a collection of test cases. It is used to aggregate tests that should be executed together.

### Test discovery

ushunit finds the tests of a test case by scanning its text for function definitions whose name starts with ```test``` and that are written with ```()``` at the beginning of a line (optionally indented with spaces and/or tabs):

```sh
test_something()        # found
  testSomethingElse ()  # found
	test_tab_indented()   # found
function test_bash()    # found (only for shells that support the 'function' keyword)
```

Tests run in the order they are defined in the file. A test defined more than once runs only once, at the position of its first definition, using its last definition (the one the shell keeps when the file is loaded).

***

## ⚡ Basic example

Here is a quick sample script to show how to write your unit case in Bourne shell. The two individual tests are defined with functions whose names start with the letter ```test```. This naming convention informs ushunit about which functions represent tests.

ushunit provides a flexible way to test individual test cases or the whole test suite.

```sh
#!/bin/sh
# file: /my_test_suite/my_first_test_case.sh

test_assertEquals_success()
{
    assertEquals "ushunit" "ushunit"
}

testAssertNotEqualsSuccess()
{
    assertNotEquals "ushunit" "USHUNIT"
}
```

Running the unit test to test an individual test case should give the following results.

```sh
$ ./ushunit /my_test_suite/my_first_test_case.sh
1..2
ok 1 - test_assertEquals_success
ok 2 - testAssertNotEqualsSuccess
# Ran 2 tests (2 asserts). Passed: 2 (2 asserts). Failed: 0 (0 asserts). Skipped: 0.
```

Running the unit test to test all test cases within the test suite should give the following results.

```sh
#!/bin/sh
# file: /my_test_suite/my_second_test_case.sh

test_root_user_exists()
{
    assertFileContains "/etc/passwd" "root:x:"
}

test_string_not_empty()
{
    assertNotNull "ushunit"
}
```

```sh
$ ./ushunit /my_test_suite/*.sh
1..4
ok 1 - test_assertEquals_success
ok 2 - testAssertNotEqualsSuccess
ok 3 - test_root_user_exists
ok 4 - test_string_not_empty
# Ran 4 tests (4 asserts). Passed: 4 (4 asserts). Failed: 0 (0 asserts). Skipped: 0.
```

You might also want to run only specific tests, you may do so with the -f option.
This option accepts an extended regex pattern as a parameter and runs only the test functions whose name matches this pattern (anywhere in the name).

```sh
#!/bin/sh
# file: /my_test_suite/my_third_test_case.sh

test_assertEquals_success()
{
    assertEquals "ushunit" "ushunit"
}

testAssertNotEquals_success()
{
    assertNotEquals "ushunit" "USHUNIT"
}

test_AssertEquals_fail()
{
    assertEquals "ushunit" "USHUNIT"
}

test_AssertEqualsSucess()
{
    assertEquals "ushunit" "ushunit"
}
```

Running the unit test with -f "success" should give the following results.

```sh
$ ./ushunit -f "success" /my_test_suite/my_third_test_case.sh
1..2
ok 1 - test_assertEquals_success
ok 2 - testAssertNotEquals_success
# Ran 2 tests (2 asserts). Passed: 2 (2 asserts). Failed: 0 (0 asserts). Skipped: 0.
```

***

## 🚥 Test results

A test **fails** if:

- any of its asserts fails; or
- the test function returns a non-zero exit code (for instance, because its last command failed); or
- the test function calls ```exit```. In this case the run is also aborted with exit code 2, since the remaining tests can no longer be executed reliably.

A failed test is reported as ```not ok```, followed by one diagnostic line per failure:

```sh
$ ./ushunit fail_example.sh
1..1
not ok 1 - test_fail
  # Failed assertEquals: custom message: expected [ushunit], but got [USHUNIT]
# Ran 1 tests (1 asserts). Passed: 0 (0 asserts). Failed: 1 (1 asserts). Skipped: 0.
```

Anything written by the tests to stdout or stderr is not part of the TAP output. It is discarded, or written to the debug log when the ```--debug``` option is used. Error messages from ushunit itself are written to stderr.

### Exit status

|Exit status|Meaning|
|---|---|
|0|All tests passed or were skipped.|
|1|At least one test failed, or no test file was given (usage is shown).|
|2|Fatal error: invalid option or filter, test file not found, an assert called with a wrong number of arguments, ```oneTimeSetUp```/```setUp```/```tearDown```/```oneTimeTearDown``` returned non-zero, a test or hook called ```exit```, the temporary directory could not be created, or the run was interrupted (INT, TERM, HUP).|

***

## 💻 Command line options

```
Usage: ./ushunit [OPTIONS] TEST_FILE...

Optional Arguments:
  -h, --help        Display this help and exit.
  -V, --version     Output version information and exit.
      --debug       Enable debug mode: keep the temporary directory and write
                    the asserts and the output of the tests to debug.log.

  -t, --temp-dir    PATH
                    Write all temporary data to this directory
                    (default: $TMPDIR or /tmp).

Test Arguments:
  -i, --enable-isolation
                    All tests within the same test file are executed within
                    a child process, ensuring that variables or functions
                    established in one file do not impact others.
  -f, --filter      PATTERN
                    Run only the tests whose name matches this extended
                    regex pattern.

Positional Arguments:
  TEST_FILE         Test file(s).
```

### Test arguments

**-i/--enable-isolation**

All tests within the same test file are executed within a child process, ensuring that variables or functions established in one file do not impact others. Please refer to the [Test isolation](#-test-isolation-sandboxing) section for more information.

**-f/--filter PATTERN**

Run only the tests whose function name matches the extended regular expression *PATTERN* (e.g. ```-f "success"``` or ```-f "^test_(foo|bar)$"```). Only functions recognized as tests are filtered, so hooks such as ```setUp``` are never run as tests. An invalid pattern is a fatal error.

### Diagnostic arguments

**--debug**

Enable debug mode. The temporary directory is not removed at the end of the run and its path is written to stderr. It contains ```debug.log```, with every assert executed and everything the tests wrote to stdout and stderr.

**-t/--temp-dir PATH**

Create the temporary directory inside *PATH* instead of ```$TMPDIR``` (or ```/tmp```). A unique ```ushunit.XXXXXX``` directory is created there, so several runs can share the same *PATH*.

***

## 📑 Asserts and Functions

All asserts return 0 (true) when they pass and 1 (false) when they fail, so they can also be used in conditions. Calling an assert with a wrong number of arguments is a fatal error. The *message* is always optional; when given, it is included in the failure report and must be quoted.

#### assertEquals [message] expected actual

Asserts that *expected* and *actual* are equal. The values can be either strings or integer values as both will be treated as strings. If the values do not compare equal, the test will fail.

#### assertNotEquals [message] unexpected actual

Asserts that *unexpected* and *actual* are not equal. The values can be either strings or integer values as both will be treated as strings. If the values do compare equal, the test will fail.

#### assertTrue [message] condition

Asserts that a given shell *condition* is true. The condition can be as simple as a shell *true* value, or a more complex shell condition expression (e.g. ```"[ -x /bin/ls ]"```).

The *condition* is evaluated with ```eval``` in a subshell: variables set by it are not visible to the test afterwards. Never build it from untrusted data.

#### assertFalse [message] condition

Asserts that a given shell *condition* is false. The condition can be as simple as a shell *false* value, or a more complex shell condition expression. The same notes of ```assertTrue``` apply.

#### assertNull [message] value

Asserts that *value* is null (an empty string).

#### assertNotNull [message] value

Asserts that *value* is not null (a non-empty string).

#### assertContains [message] [regex] container content

Asserts that *container* contains *content*. The *container* and *content* can be either a string or integer value as both will be treated as strings.

The *regex* is optional and must be *true* or *false* (default); any other value is a fatal error. If *true*, *content* is treated as an extended regular expression and matched against each line of *container*; an invalid expression makes the assert fail. If *false*, *content* is matched literally and must appear as a whole in *container*, even if it spans multiple lines.

*Note:* with three arguments, a first argument equal to *true* or *false* is always taken as the *regex* flag, never as a message.

#### assertNotContains [message] [regex] container content

Asserts that *container* does not contain *content*. The same rules of ```assertContains``` apply.

#### assertFileContains [message] [regex] file content

Asserts that the content of *file* contains *content*, which is searched line by line (with ```grep -F```, or ```grep -E``` when *regex* is *true*). The assert fails if *file* does not exist or cannot be read. The same notes about *regex* of ```assertContains``` apply.

#### assertFileNotContains [message] [regex] file content

Asserts that the content of *file* does not contain *content*. The assert fails if *file* does not exist or cannot be read. The same rules of ```assertFileContains``` apply.

#### assertFileExists [message] file

Asserts that *file* exists and is a regular file.

#### assertFileNotExists [message] file

Asserts that *file* does not exist (or is not a regular file).

#### assertDirectoryExists [message] directory

Asserts that *directory* exists.

#### assertDirectoryNotExists [message] directory

Asserts that *directory* does not exist.

#### oneTimeSetUp

Function called before executing any tests. Typically, it's utilized to set up the environment for all tests within a test case, such as creating directories for output or setting environment variables. The default implementation does nothing.

#### oneTimeTearDown

Function called after executing all tests. Useful for tasks like removing temporary files or directories. The default implementation does nothing.

#### setUp

Function called immediately before each test. The default implementation does nothing.

#### tearDown

Function called immediately after each test. This is called even if the test failed. The default implementation does nothing.

If any of these four functions returns a non-zero exit code, the run is aborted with exit code 2. They are reset to the default implementation before each test case, so they never leak into the next test case.

***

## 📌 Skipping tests

#### skipTest [message]

Calling this during a test function will skip the current test. The *message* is optional and must be quoted. Asserts of a skipped test are not counted, and a skipped test never fails.

```sh
#!/bin/sh
# file: skiptest_example.sh

test_tar_directory()
{
  if commandExists "tar"; then
    assertTrue "tar -zcf file.tar.gz directory"
  else
    skipTest "tar is not available on the system"
  fi
}
```

```sh
$ ./ushunit skiptest_example.sh
1..1
ok 1 - test_tar_directory # Skipped: tar is not available on the system
# Ran 1 tests (0 asserts). Passed: 0 (0 asserts). Failed: 0 (0 asserts). Skipped: 1.
```

***

## 🐶 Helpers

#### commandExists command

Returns 0 (true) if *command* exists (is available on the system) and 1 (false) otherwise. The *command* must be quoted. It is never evaluated by the shell, so it is safe to pass any value.

```sh
#!/bin/sh

test_tar_directory()
{
  if commandExists "tar"; then
    assertTrue "tar -zcf file.tar.gz directory"
  else
    skipTest
  fi
}
```

***

## 📝 Constants

The following constants can be used within test cases and will be replaced at runtime:

|Constant|Replacement|
|---|---|
|USHUNIT_TEMP_DIR|Full (absolute) path to the temp directory created by ushunit at runtime. It will be automatically cleaned up upon exit of ushunit. Changing this variable in a test does not change the directory used and removed by ushunit.|

***

## 🚦 Test isolation (sandboxing)

When the ```-i/--enable-isolation``` option is utilized, all tests within the same test case are executed within a child process (sandbox). Consequently, each test case runs within its isolated environment, ensuring that variables or functions established in one test case do not impact others.

Let's suppose you have the following test suite (with two test cases).

```sh
#!/bin/sh
# file: test_case_01.sh

oneTimeSetUp()
{
  # stub
  date()
  {
    printf %b "1234567890"
  }
}

test_date()
{
  __actual=`date "+%s"`
  assertEquals "1234567890" "${__actual}"
}
```

```sh
#!/bin/sh
# file: test_case_02.sh

test_new_date()
{
  __actual=`date "+%s"`
  assertNotEquals "1234567890" "${__actual}"
}
```

If isolation is disabled (default behavior), the stub ```date``` function defined in the test case ```test_case_01.sh``` will persist across all tests within the test suite.

```sh
$ ./ushunit test_suite/test_case_01.sh test_suite/test_case_02.sh
1..2
ok 1 - test_date
not ok 2 - test_new_date
  # Failed assertNotEquals: expected not [1234567890]
# Ran 2 tests (2 asserts). Passed: 1 (1 asserts). Failed: 1 (1 asserts). Skipped: 0.
```

If isolation is enabled, the stub ```date``` function defined in the test case ```test_case_01.sh``` will not impact other test cases as it will only be available within the test case it was defined.

```sh
$ ./ushunit --enable-isolation test_suite/test_case_01.sh test_suite/test_case_02.sh
1..2
ok 1 - test_date
ok 2 - test_new_date
# Ran 2 tests (2 asserts). Passed: 2 (2 asserts). Failed: 0 (0 asserts). Skipped: 0.
```

Tests within the same test case always share the same shell, so variables set by one test are visible to the next ones.

***

## ⚙️ Execution environment

Test cases are loaded with the ```.``` (dot) command into the shell running ushunit (or into the child process, with isolation enabled). Keep in mind that:

- the following settings made by ushunit also apply to the code under test: ```LANG=C``` and ```LC_ALL=C```, ```umask 027```, all aliases removed, and system directories (```/usr/xpg4/bin```, ```/bin```, ```/usr/bin```, ```/usr/local/bin```, ```/opt/homebrew/bin```, among others) prepended to ```PATH```;
- ```set -u``` is not active while test code runs, so tests may reference unset variables;
- file descriptors 8 and 9 are used by ushunit and should not be redirected by tests;
- variables and functions whose name starts with ```__ushunit_``` or ```__USHUNIT_``` are reserved.

***

## 💙 Contributing

You are always welcome to contribute to the project. Please read our [Contributing Guide](CONTRIBUTING.md) before submitting a Pull Request to the project.
