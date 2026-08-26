#!/bin/bash
# Manual deployment pipeline used on app-tier-1a.
# Run from the project root (Java-Login-App) after every code change.

set -e

echo "== Building WAR =="
mvn clean package -DskipTests

echo "== Migrating javax.servlet -> jakarta.servlet (Tomcat 10 requirement) =="
java -jar /usr/share/tomcat-jakartaee-migration/lib/jakartaee-migration-shaded.jar \
    target/*.war app-migrated.war

echo "== Clearing default ROOT app (shadows deployed WARs on Tomcat 10) =="
sudo rm -rf /var/lib/tomcat10/webapps/ROOT
sudo rm -f /var/lib/tomcat10/webapps/ROOT.war

echo "== Deploying =="
sudo cp app-migrated.war /var/lib/tomcat10/webapps/ROOT.war

echo "== Restarting Tomcat =="
sudo systemctl restart tomcat10

echo "== Done. Check: sudo systemctl status tomcat10 =="
