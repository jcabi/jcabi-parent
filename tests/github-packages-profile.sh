#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2012-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

set -euo pipefail

parent=$(cd "$(dirname "$0")/.." && pwd)
temp=$(mktemp -d)
trap 'rm -rf "${temp}"' EXIT

fixture() {
  local base=$1
  local name=$2
  local extra=$3
  mkdir -p "${base}/parent" "${base}/${name}/src/main/java/fake"
  cp "${parent}/pom.xml" "${base}/parent/pom.xml"
  cat >"${base}/pom.xml" <<POM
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
  cat >"${base}/${name}/pom.xml" <<POM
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
  ${extra}
</project>
POM
  cat >"${base}/${name}/src/main/java/fake/Book.java" <<JAVA
package fake;

/**
 * Book.
 * @since 0.1
 */
public interface Book {
}
JAVA
  git -C "${base}" init --quiet
  git -C "${base}" add .
  git -C "${base}" -c user.name=fake -c user.email=fake@example.com \
    commit --quiet --message 'Initial'
}

deploy() {
  local base=$1
  mvn --batch-mode --quiet --file "${base}/pom.xml" -Pgithub-packages \
    -DskipTests \
    "-DaltDeploymentRepository=fake::file://${base}/repository" deploy
}

published() {
  local base=$1
  local name=$2
  local story=$3
  for classifier in sources javadoc; do
    if [ ! -f "${base}/repository/fake/${name}/0.0.1/${name}-0.0.1-${classifier}.jar" ]; then
      echo "GitHub Packages profile must publish the -${classifier}.jar of ${name} ${story}" >&2
      exit 1
    fi
  done
}

name="artifact${RANDOM}"
fixture "${temp}/plain" "${name}" ''
deploy "${temp}/plain"
published "${temp}/plain" "${name}" 'by default'

name="artifact${RANDOM}"
fixture "${temp}/custom" "${name}" "
  <properties>
    <jcabi.sources.skip>true</jcabi.sources.skip>
  </properties>
  <build>
    <plugins>
      <plugin>
        <artifactId>maven-source-plugin</artifactId>
        <executions>
          <execution>
            <id>artifact-sources</id>
            <goals>
              <goal>jar</goal>
            </goals>
            <configuration>
              <outputDirectory>\${project.build.directory}/own${RANDOM}</outputDirectory>
            </configuration>
          </execution>
        </executions>
      </plugin>
    </plugins>
  </build>"
deploy "${temp}/custom"
published "${temp}/custom" "${name}" 'when the project attaches its own sources'
