#!/bin/sh
#
# K2HASH
#
# Copyright 2015 Yahoo Japan Corporation.
#
# K2HASH is key-valuew store base libraries.
# K2HASH is made for the purpose of the construction of
# original KVS system and the offer of the library.
# The characteristic is this KVS library which Key can
# layer. And can support multi-processing and multi-thread,
# and is provided safely as available KVS.
#
# For the full copyright and license information, please view
# the license file that was distributed with this source code.
#
# AUTHOR:   Takeshi Nakatani
# CREATE:   Fri 21 Oct 2016
# REVISION:
#

#==========================================================
# Common Variables
#==========================================================
PRGNAME=$(basename "$0")
SCRIPTDIR=$(dirname "$0")
SCRIPTDIR=$(cd "${SCRIPTDIR}" || exit 1; pwd)
SRCTOP=$(cd "${SCRIPTDIR}"/.. || exit 1; pwd)
if [ -f "${SRCTOP}"/src/binding.gyp ]; then
	BUILDDIR="${SRCTOP}/src/build/Release"
else
	BUILDDIR="${SRCTOP}/build/Release"
fi

CMD_PREFIX="unit_"
CMD_SUFFIX=".ts"
CMD_CJS_SUFFIX=".js"
SCRIPT_DEBUG_MODE=""
SCRIPT_DEBUG_LOG=""
SCRIPT_CJS_MODE=0
LIB_DEBUG_MODE=""
LIB_DEBUG_LOG=""
COMMAND=""

INDEX_D_MTS_FILENAME="index.d.mts"
TMP_INDEX_D_MTS="${SRCTOP}/${INDEX_D_MTS_FILENAME}"

#==========================================================
# Utility functions
#==========================================================
#
# Escape sequence
#
SetColor()
{
	CBLD=$(printf '\033[1m')
	CREV=$(printf '\033[7m')
	CRED=$(printf '\033[31m')
	CYEL=$(printf '\033[33m')
	CGRN=$(printf '\033[32m')
	CDEF=$(printf '\033[0m')
}

UnSetColor()
{
	CBLD=""
	CREV=""
	CRED=""
	CYEL=""
	CGRN=""
	CDEF=""
}

if [ -t 1 ]; then
	SetColor
else
	UnSetColor
fi

#--------------------------------------------------------------
# Message functions
#--------------------------------------------------------------
# [NOTE]
# Do not use "${ENV:-<default>}", because when redirect file is not specify,
# ee need to use "/dev/stdout". The "/dev/stdout" is not always defined all
# OSes.
#
PRNTITLE()
{
	if [ -n "${SCRIPT_DEBUG_LOG}" ]; then
		{
			echo "${CGRN}---------------------------------------------------------------------${CDEF}"
			echo "${CGRN}${CREV}[TITLE]${CDEF} ${CGRN}$*${CDEF}"
			echo "${CGRN}---------------------------------------------------------------------${CDEF}"
		} >> "${SCRIPT_DEBUG_LOG}"
	else
		echo "${CGRN}---------------------------------------------------------------------${CDEF}"
		echo "${CGRN}${CREV}[TITLE]${CDEF} ${CGRN}$*${CDEF}"
		echo "${CGRN}---------------------------------------------------------------------${CDEF}"
	fi
}

PRNERR()
{
	if [ -n "${SCRIPT_DEBUG_LOG}" ]; then
		echo "${CBLD}${CRED}[ERROR]${CDEF} ${CRED}$*${CDEF}" >> "${SCRIPT_DEBUG_LOG}"
	else
		echo "${CBLD}${CRED}[ERROR]${CDEF} ${CRED}$*${CDEF}"
	fi
}

PRNWARN()
{
	if [ -n "${SCRIPT_DEBUG_LOG}" ]; then
		echo "${CBLD}${CYEL}[WARNING]${CDEF} ${CYEL}$*${CDEF}" >> "${SCRIPT_DEBUG_LOG}"
	else
		echo "${CBLD}${CYEL}[WARNING]${CDEF} ${CYEL}$*${CDEF}"
	fi
}

PRNINFO()
{
	if [ "${SCRIPT_DEBUG_MODE}" = "INFO" ]; then
		if [ -n "${SCRIPT_DEBUG_LOG}" ]; then
			echo "${CREV}[INFO]${CDEF} $*" >> "${SCRIPT_DEBUG_LOG}"
		else
			echo "${CREV}[INFO]${CDEF} $*"
		fi
	fi
}

PRNSUCCESS()
{
	if [ -n "${SCRIPT_DEBUG_LOG}" ]; then
		{
			echo ""
			echo "${CBLD}${CGRN}${CREV}[SUCCEED]${CDEF} ${CGRN}$*${CDEF}"
			echo ""
		} >> "${SCRIPT_DEBUG_LOG}"
	else
		echo ""
		echo "${CBLD}${CGRN}${CREV}[SUCCEED]${CDEF} ${CGRN}$*${CDEF}"
		echo ""
	fi
}

PRNFAILURE()
{
	if [ -n "${SCRIPT_DEBUG_LOG}" ]; then
		{
			echo ""
			echo "${CBLD}${CRED}${CREV}[FAILURE]${CDEF} ${CRED}$*${CDEF}"
			echo ""
		} >> "${SCRIPT_DEBUG_LOG}"
	else
		echo ""
		echo "${CBLD}${CGRN}${CREV}[SUCCEED]${CDEF} ${CGRN}$*${CDEF}"
		echo ""
	fi
}

#==========================================================
# Commands
#==========================================================
COMMANDS="
	all
	k2hash
	k2hqueue
	k2hkeyqueue
"

CheckCommands()
{
	for command in ${COMMANDS}; do
		if [ -n "$1" ] && [ "$1" = "${command}" ]; then
			echo "${command}"
			return 0
		fi
	done
	echo ""
	return 1
}

#==========================================================
# Utility
#==========================================================
# shellcheck disable=SC2317,SC2329
cleanup_temp_file()
{
	trap - EXIT HUP INT QUIT TERM

	if [ -L "${TMP_INDEX_D_MTS}" ] || [ -f "${TMP_INDEX_D_MTS}" ]; then
		rm -f "${TMP_INDEX_D_MTS}" >/dev/null 2>&1
	fi
}

#==========================================================
# Parse arguments
#==========================================================
PrintUsage()
{
	echo "Usage:   $1 [--debuglevel(-d) <mode>] [--logfile(-l) <path>] [--libdebuglevel(-ld) <mode> [--liblogfile(-ll) <path>]] [--commonjs(-cjs)] Command"
	echo ""
	echo "Command:"
	echo "  all          Run all test"
	echo "  k2hash       Run only k2hash test"
	echo "  k2hqueue     Run only k2hqueue test"
	echo "  k2hkeyqueue  Run only k2hkeyqueue test"
	echo ""
	echo "Option:"
	echo "  --debuglevel(-d) <mode>     Specifies the debug level(INFO / ERR) for this script.(default: ERR)"
	echo "  --logfile(-l) <path>        Specifies the file path for writing this script output."
	echo "  --libdebuglevel(-ld) <mode> Specifies the debug level(INFO / WARN / ERR / SILENT) for K2HASH library.(default: SILENT)"
	echo "  --liblogfile(-ll) <path>    Specifies the file path for writing K2HASH library debug messages."
	echo "  --commonjs(-cjs)            Specifies that the test will be performed using CommonJS."
	echo ""
	echo "Note:"
	echo "  The file path is required to output K2HASH library debug messages."
	echo "  If that file path is not specified, K2HASH library debug level will not be set."
	echo "  If \"--libdebuglevel(-ld)\" is specified but \"--liblogfile(-ll)\" is not,"
	echo "  the value of \"--logfile(-l)\" will be used instead."
	echo "  You can also specify \"K2HDBGMODE\" and \"K2HDBGFILE\" environment variables"
	echo "  (if \"--libdebuglevel(-ld)\" and \"--liblogfile(-ll)\" are not set)."
	echo ""
}

while [ $# -ne 0 ]; do
	if [ -z "$1" ]; then
		break

	elif echo "$1" | grep -q -i -e "^-h$" -e "^--help$"; then
		PrintUsage "${PRGNAME}"
		exit 0

	elif echo "$1" | grep -q -i -e "^-d$" -e "^--debuglevel$"; then
		#
		# DEBUG option
		#
		if [ -n "${SCRIPT_DEBUG_MODE}" ]; then
			PRNERR "Already specified --debuglevel(-d) option (${SCRIPT_DEBUG_MODE}), thus could not set debug level $1."
			exit 1
		fi
		shift
		if [ $# -eq 0 ]; then
			PRNERR "--debuglevel(-d) option needs parameter(info/warn/err/silent)"
			exit 1
		fi
		if echo "$1" | grep -q -i -e "^inf$" -e "^info$"; then
			SCRIPT_DEBUG_MODE="INFO"
		elif echo "$1" | grep -q -i -e "^err$" -e "^error$"; then
			SCRIPT_DEBUG_MODE="ERR"
		else
			PRNERR "Unknown --debuglevel(-d) option parameter(info/err) : $1"
			exit 1
		fi

	elif echo "$1" | grep -q -i -e "^-l$" -e "^--logfile$"; then
		#
		# LOG FILE option
		#
		if [ -n "${SCRIPT_DEBUG_LOG}" ]; then
			PRNERR "Already specified --logfile(-l) option (${SCRIPT_DEBUG_LOG}), thus could not set log file path $1."
			exit 1
		fi
		shift
		if [ $# -eq 0 ]; then
			PRNERR "--logfile(-l) option needs parameter"
			exit 1
		fi
		SCRIPT_DEBUG_LOG="$1"

	elif echo "$1" | grep -q -i -e "^-ld$" -e "^--libdebuglevel$"; then
		#
		# DEBUG option
		#
		if [ -n "${LIB_DEBUG_MODE}" ]; then
			PRNERR "Already specified --libdebuglevel(-ld) option (${LIB_DEBUG_MODE}), thus could not set debug level $1."
			exit 1
		fi
		shift
		if [ $# -eq 0 ]; then
			PRNERR "--libdebuglevel(-ld) option needs parameter(info/warn/err/silent)"
			exit 1
		fi
		if echo "$1" | grep -q -i "^info$"; then
			LIB_DEBUG_MODE="INFO"
		elif echo "$1" | grep -q -i -e "^wan$" -e "^warn$" -e "^warning$"; then
			LIB_DEBUG_MODE="WAN"
		elif echo "$1" | grep -q -i -e "^err$" -e "^error$"; then
			LIB_DEBUG_MODE="ERR"
		elif echo "$1" | grep -q -i -e "^silent$" -e "^slt$"; then
			LIB_DEBUG_MODE="SILENT"
		else
			PRNERR "Unknown --libdebuglevel(-ld) option parameter(info/warn/err/silent) : $1"
			exit 1
		fi

	elif echo "$1" | grep -q -i -e "^-ll$" -e "^--liblogfile$"; then
		#
		# LOG FILE option
		#
		if [ -n "${LIB_DEBUG_LOG}" ]; then
			PRNERR "Already specified --liblogfile(-ll) option (${LIB_DEBUG_LOG}), thus could not set log file path $1."
			exit 1
		fi
		shift
		if [ $# -eq 0 ]; then
			PRNERR "--liblogfile(-ll) option needs parameter"
			exit 1
		fi
		LIB_DEBUG_LOG="$1"

	elif echo "$1" | grep -q -i -e "^-cjs$" -e "^--commonjs$"; then
		#
		# CommonJS test
		#
		if [ "${SCRIPT_CJS_MODE}" -ne 0 ]; then
			PRNERR "Already specified --commonjs(-cjs) option."
			exit 1
		fi
		SCRIPT_CJS_MODE=1

	else
		#
		# Run test command
		#
		if [ -n "${COMMAND}" ]; then
			PRNERR "Already specified command name(${COMMAND}), could not specify multi command $1"
			exit 1
		fi
		if ! COMMAND=$(CheckCommands "$1"); then
			PRNERR "$1 is not command name"
			exit 1
		fi
	fi
	shift
done

#----------------------------------------------------------
# Set default parameter if needs
#----------------------------------------------------------
#
# Set Command
#
if [ -z "${COMMAND}" ]; then
	COMMAND="all"
fi
if [ "${COMMAND}" = "all" ]; then
	COMMAND="k2hash k2hqueue k2hkeyqueue"
fi

#
# Set from environments if not set option.
#
if [ -z "${LIB_DEBUG_MODE}" ] && [ -n "${K2HDBGMODE}" ]; then
	# other than "SILENT"
	if echo "${K2HDBGMODE}" | grep -q -i "^info$"; then
		LIB_DEBUG_MODE="INFO"
	elif echo "${K2HDBGMODE}" | grep -q -i -e "^wan$" -e "^warn$" -e "^warning$"; then
		LIB_DEBUG_MODE="WAN"
	elif echo "${K2HDBGMODE}" | grep -q -i -e "^err$" -e "^error$"; then
		LIB_DEBUG_MODE="ERR"
	fi
fi
if [ -z "${LIB_DEBUG_LOG}" ] && [ -n "${K2HDBGFILE}" ]; then
	LIB_DEBUG_LOG="${K2HDBGFILE}"
fi

#
# Check debug mode/file for K2HASH library
#
if [ -z "${LIB_DEBUG_MODE}" ]; then
	if [ -n "${LIB_DEBUG_LOG}" ]; then
		PRNERR "\"--libdebuglevel(-ld)\" or \"K2HDBGMODE\" is not set or \"SILENT\" is specified, but \"--liblogfile(-ll)\" or \"K2HDBGFILE\" is set."
		exit 1
	fi
	# Set default(=no logging)
	LIB_DEBUG_MODE="SILENT"
	LIB_DEBUG_LOG="/dev/null"
else
	if [ -z "${LIB_DEBUG_LOG}" ]; then
		# check script log file path
		if [ -z "${SCRIPT_DEBUG_LOG}" ]; then
			PRNERR "\"--libdebuglevel(-ld)\" or \"K2HDBGMODE\" is specified(other than \"SILENT\"), but \"--liblogfile(-ll)\" or \"K2HDBGFILE\" or \"SCRIPT_DEBUG_LOG\" is not set."
			exit 1
		fi
		LIB_DEBUG_LOG="${SCRIPT_DEBUG_LOG}"
	fi
fi

#
# Set debug mode
#
if [ -z "${SCRIPT_DEBUG_MODE}" ]; then
	SCRIPT_DEBUG_MODE="ERR"
fi
if [ -n "${SCRIPT_DEBUG_LOG}" ]; then
	UnSetColor
fi

#
# Create index.d.mts file for CommonJS test
#
if [ "${SCRIPT_CJS_MODE}" -ne 0 ]; then
	PRNINFO "Tests are executed as CommonJS. Create a file named ${INDEX_D_MTS_FILENAME} in the root directory."

	#
	# Check file
	#
	if [ -L "${TMP_INDEX_D_MTS}" ]; then
		PRNERR "The file ${TMP_INDEX_D_MTS} already exists, and it is a symbolic link."
		exit 1
	elif [ -f "${TMP_INDEX_D_MTS}" ]; then
		if ! rm -f "${TMP_INDEX_D_MTS}" >/dev/null 2>&1; then
			PRNERR "The file ${TMP_INDEX_D_MTS} already exists, but cannnot remove it."
			exit 1
		fi
		PRNWARN "The file ${TMP_INDEX_D_MTS} already exists, and remove it."
	elif [ -e "${TMP_INDEX_D_MTS}" ]; then
		PRNERR "The file ${TMP_INDEX_D_MTS} already exists, but it is not a regular file."
		exit 1
	fi

	#
	# Create file
	#
	{
		echo "/*"
		echo "* ${INDEX_D_MTS_FILENAME} for test as CommonJS"
		echo "*"
		echo "* This file is automatically generated by ${PRGNAME} to facilitate running"
		echo "* tests as CommonJS. In principle, this file is deleted once the test execution"
		echo "* is complete."
		echo "*"
		echo "* Please DO NOT COMMIT this file to git."
		echo "*"
		echo "*/"
		echo ""
		echo "import k2hash = require('./types/index.js');"
		echo ""
		echo "export default k2hash;"
		echo "export const K2hNode: typeof k2hash.K2hNode;"
		echo "export const K2hQueue: typeof k2hash.K2hQueue;"
		echo "export const K2hKeyQueue: typeof k2hash.K2hKeyQueue;"
		echo ""
		echo "/*"
		echo "* EOF"
		echo "*/"
	} > "${TMP_INDEX_D_MTS}"

	PRNINFO "Created the file ${TMP_INDEX_D_MTS} for test as CommonJS."

	#
	# Set trap
	#
	trap cleanup_temp_file EXIT HUP INT QUIT TERM
fi

#----------------------------------------------------------
# node path(relative path from SRCTOP) for k2hash
#----------------------------------------------------------
if [ -n "${NODE_PATH}" ]; then
	K2HASH_NODE_PATH="${NODE_PATH}:"
fi
K2HASH_NODE_PATH="${K2HASH_NODE_PATH}${BUILDDIR}"

#==========================================================
# Executing(current at SRCTOP)
#==========================================================
cd "${SRCTOP}" || exit 1

#
# Check mocha path
#
if ! npm list mocha --depth=0 >/dev/null 2>&1; then
	PRNINFO "Not found mocha package, so try to install it."
	if ! npm install mocha >/dev/null 2>&1; then
		PRNERR "Could not install mocha."
		exit 1
	fi
fi
if [ -f "${SRCTOP}/node_modules/.bin/mocha" ]; then
	MOCHA_BIN="${SRCTOP}/node_modules/.bin/mocha"
else
	PRNERR "Not found mocha program"
	exit 1
fi

#
# Make mocha parameters
#
if [ "${SCRIPT_CJS_MODE}" -eq 0 ]; then
	#
	# TS test
	#
	if [ ! -f "${SRCTOP}/tests/esm_wrapper.mjs" ]; then
		PRNERR "Not found esm_wrapper.mjs file"
		exit 1
	fi
	PRINT_CJS_MODE=""
	ESM_LOADER_FILE="${SRCTOP}/tests/esm_wrapper.mjs"
	ESM_IMPORT_OPT="--import ${ESM_LOADER_FILE}"
	ESM_EXPR_OPT="--experimental-specifier-resolution=node"

	TEST_FILE_DIR_PATH="${SCRIPTDIR}"
	TEST_FILE_SUFFIX="${CMD_SUFFIX}"
else
	#
	# CJS test
	#
	PRINT_CJS_MODE=" (CommonJS)"
	ESM_IMPORT_OPT=""
	ESM_EXPR_OPT=""

	#
	# See. dirname in tsconfig.tests.json file
	#
	TESTS_DIRNAME="tests_cjs"
	TEST_FILE_DIR_PATH="${SRCTOP}/${TESTS_DIRNAME}"
	if [ ! -d "${TEST_FILE_DIR_PATH}" ]; then
		PRNINFO "Not found ${TEST_FILE_DIR_PATH} directory, thus try to run \"npm run build:ts:tests:cjs\""
		if [ -n "${SCRIPT_DEBUG_LOG}" ]; then
			if ! npm run build:ts:tests:cjs >>"${SCRIPT_DEBUG_LOG}" 2>&1; then
				PRNERR "Failed to run \"npm run build:ts:tests:cjs\" for creating ${TEST_FILE_DIR_PATH} directory and files."
				exit 1
			fi
		else
			if ! npm run build:ts:tests:cjs; then
				PRNERR "Failed to run \"npm run build:ts:tests:cjs\" for creating ${TEST_FILE_DIR_PATH} directory and files."
				exit 1
			fi
		fi
	fi
	TEST_FILE_SUFFIX="${CMD_CJS_SUFFIX}"
fi

#
# Run command
#
TEST_RESULT=0
for ONE_COMMAND in ${COMMAND}; do
	PRNTITLE "Test : ${ONE_COMMAND}${PRINT_CJS_MODE}"

	PRNINFO "Run : NODE_PATH=${K2HASH_NODE_PATH} K2HDBGMODE=${LIB_DEBUG_MODE} K2HDBGFILE=${LIB_DEBUG_LOG} node ${ESM_IMPORT_OPT} ${ESM_EXPR_OPT} ${MOCHA_BIN} ${TEST_FILE_DIR_PATH}/${CMD_PREFIX}${ONE_COMMAND}${TEST_FILE_SUFFIX}"

	_ONE_RESULT=0
	if [ -n "${SCRIPT_DEBUG_LOG}" ]; then
		if ! /bin/sh -c "NODE_PATH=${K2HASH_NODE_PATH} K2HDBGMODE=${LIB_DEBUG_MODE} K2HDBGFILE=${LIB_DEBUG_LOG} node ${ESM_IMPORT_OPT} ${ESM_EXPR_OPT} ${MOCHA_BIN} ${TEST_FILE_DIR_PATH}/${CMD_PREFIX}${ONE_COMMAND}${TEST_FILE_SUFFIX} >>${SCRIPT_DEBUG_LOG} 2>&1"; then
			_ONE_RESULT=1
		fi
	else
		if ! /bin/sh -c "NODE_PATH=${K2HASH_NODE_PATH} K2HDBGMODE=${LIB_DEBUG_MODE} K2HDBGFILE=${LIB_DEBUG_LOG} node ${ESM_IMPORT_OPT} ${ESM_EXPR_OPT} ${MOCHA_BIN} ${TEST_FILE_DIR_PATH}/${CMD_PREFIX}${ONE_COMMAND}${TEST_FILE_SUFFIX}"; then
			_ONE_RESULT=1
		fi
	fi
	if [ "${_ONE_RESULT}" -ne 0 ]; then
		PRNFAILURE "Test: ${ONE_COMMAND}"
		TEST_RESULT=1
	else
		PRNSUCCESS "Test: ${ONE_COMMAND}"
	fi
done
if [ "${TEST_RESULT}" -ne 0 ]; then
	PRNERR "All tests are complete but there are errors."
	exit 1
fi

exit 0

#
# Local variables:
# tab-width: 4
# c-basic-offset: 4
# End:
# vim600: noexpandtab sw=4 ts=4 fdm=marker
# vim<600: noexpandtab sw=4 ts=4
#
