# Maven Central Staging Runbook — Step 27

All 10 stageable repos have the `sonatype-staging` Maven profile configured. GPG key
`92A0F90DEC2F81A258D257514E31F70388F04EA8` (short id `4E31F70388F04EA8`) is loaded in
the operator's keyring.

## Prerequisites (operator setup)

1. **Sonatype OSSRH credentials in `~/.m2/settings.xml` :**
   ```xml
   <settings>
     <servers>
       <server>
         <id>ossrh</id>
         <username>YOUR_SONATYPE_USERNAME</username>
         <password>YOUR_SONATYPE_TOKEN</password>
       </server>
     </servers>
   </settings>
   ```

2. **GPG passphrase cached in agent** (the maven-gpg-plugin will otherwise time out) :
   ```bash
   echo "test" | gpg --clearsign --default-key 4E31F70388F04EA8 > /dev/null
   # GPG prompts once, caches in agent for ~10 minutes
   ```

## Stage all 10 artefacts

```bash
for repo in \
    carvetrace-protocol \
    carvetrace-sdk-java-core \
    carvetrace-sdk-java-pro \
    carvetrace-sdk-spring-boot-starter \
    carvetrace-verify \
    carvetrace-sdk-adapter-kafka \
    carvetrace-sdk-adapter-jdbc \
    carvetrace-sdk-adapter-s3 \
    carvetrace-sdk-adapter-file \
    carvetrace-sdk-adapter-rocksdb ; do
  echo "=== Staging $repo ==="
  cd "/home/othman/projects/$repo"
  mvn deploy -P sonatype-staging \
      -Dmaven.test.skip=true \
      -Dcheckstyle.skip=true \
      -Dspotless.check.skip=true \
      -Dgpg.keyname=4E31F70388F04EA8 \
      || { echo "FAIL: $repo" ; break ; }
done
```

## Order matters

Build + stage in dependency order :
1. `carvetrace-protocol` (no internal deps)
2. `carvetrace-sdk-java-core` (depends on protocol)
3. `carvetrace-verify` (depends on protocol + core)
4. `carvetrace-sdk-java-pro` (depends on core + verify)
5. `carvetrace-sdk-adapter-*` (depend on core)
6. `carvetrace-sdk-spring-boot-starter` (depends on pro)

## Verify staging state

After `mvn deploy`, log into [https://s01.oss.sonatype.org/](https://s01.oss.sonatype.org/),
navigate to **Staging Repositories**, and inspect the `maaryamindcarvetrace-XXXX` staging
repo. Verify all 10 artefacts present with `.pom`, `.jar`, `-sources.jar`, `-javadoc.jar`,
each accompanied by `.asc` GPG signatures.

## Release (separate operator step)

Step 27 says **stage only, NOT release**. Releasing (which actually pushes to
Maven Central) is a separate operator action :

```bash
# After verifying staging contents
mvn nexus-staging:close -P sonatype-staging   # closes for verification
# Wait for Sonatype validation (~5 min)
mvn nexus-staging:release -P sonatype-staging # publishes to Central
```

Per the operator-action boundary, the `release` step requires explicit operator
authorization (separate from this REPACKAGING.FULL session).
