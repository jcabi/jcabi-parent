#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2012-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

set -euo pipefail

parent=$(cd "$(dirname "$0")/.." && pwd)
temp=$(mktemp -d)
trap 'rm -rf "${temp}"' EXIT
name="artifact${RANDOM}"
mkdir "${temp}/parent"
cp "${parent}/pom.xml" "${temp}/parent/pom.xml"
cat >"${temp}/pom.xml" <<POM
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <groupId>fake</groupId>
  <artifactId>reactor${RANDOM}</artifactId>
  <version>0.0.1</version>
  <packaging>pom</packaging>
  <modules>
    <module>parent</module>
    <module>${name}</module>
  </modules>
</project>
POM
mkdir -p "${temp}/${name}/src/main/java/fake"
cat >"${temp}/${name}/pom.xml" <<POM
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <parent>
    <groupId>com.jcabi</groupId>
    <artifactId>parent</artifactId>
    <version>1.0-SNAPSHOT</version>
    <relativePath>../parent/pom.xml</relativePath>
  </parent>
  <groupId>fake</groupId>
  <artifactId>${name}</artifactId>
  <version>0.0.1</version>
</project>
POM
cat >"${temp}/${name}/src/main/java/fake/Book.java" <<JAVA
package fake;

/**
 * Book.
 * @since 0.1
 */
public interface Book {
}
JAVA
git -C "${temp}" init --quiet
git -C "${temp}" add .
git -C "${temp}" -c user.name=fake -c user.email=fake@example.com \
  commit --quiet --message 'Initial'
mvn --batch-mode --quiet --file "${temp}/pom.xml" -Pgithub-packages \
  -DskipTests package
for classifier in sources javadoc; do
  if [ ! -f "${temp}/${name}/target/${name}-0.0.1-${classifier}.jar" ]; then
    echo "GitHub Packages profile must build the -${classifier}.jar of ${name}" >&2
    exit 1
  fi
done
