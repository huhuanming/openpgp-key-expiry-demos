import java.io.ByteArrayInputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.Security;
import java.util.Date;
import java.util.List;

import org.bouncycastle.jce.provider.BouncyCastleProvider;
import org.bouncycastle.openpgp.PGPPublicKey;
import org.bouncycastle.openpgp.PGPPublicKeyRingCollection;
import org.bouncycastle.openpgp.PGPSignature;
import org.bouncycastle.openpgp.PGPSignatureList;
import org.bouncycastle.openpgp.PGPUtil;
import org.bouncycastle.openpgp.jcajce.JcaPGPObjectFactory;
import org.bouncycastle.openpgp.operator.jcajce.JcaKeyFingerprintCalculator;
import org.bouncycastle.openpgp.operator.jcajce.JcaPGPContentVerifierBuilderProvider;

public class VerifyAndroidBC {
  public static void main(String[] args) throws Exception {
    Security.addProvider(new BouncyCastleProvider());

    Path workingDir = Path.of(System.getProperty("user.dir"));
    Path fixtureDir = workingDir.resolve("..").resolve("fixtures").normalize();
    Path publicKeyPath = args.length > 0
        ? Path.of(args[0])
        : fixtureDir.resolve("public_key.asc");
    Path signaturePath = args.length > 1
        ? Path.of(args[1])
        : fixtureDir.resolve("signed_before_expiry.asc");

    String publicKeyArmored = Files.readString(publicKeyPath, StandardCharsets.UTF_8);
    String cleartextSignature = Files.readString(signaturePath, StandardCharsets.UTF_8);

    List<String> lines = cleartextSignature.lines().toList();
    int hashHeaderIdx = -1;
    int sigStartIdx = -1;
    int sigEndIdx = -1;
    for (int i = 0; i < lines.size(); i++) {
      String line = lines.get(i);
      if (hashHeaderIdx < 0 && line.startsWith("Hash:")) {
        hashHeaderIdx = i;
      }
      if (sigStartIdx < 0 && line.equals("-----BEGIN PGP SIGNATURE-----")) {
        sigStartIdx = i;
      }
      if (sigEndIdx < 0 && line.equals("-----END PGP SIGNATURE-----")) {
        sigEndIdx = i;
      }
    }

    if (hashHeaderIdx < 0 || sigStartIdx < 0 || sigEndIdx < 0) {
      throw new IllegalStateException("Invalid cleartext signature format");
    }

    int bodyStartIdx = hashHeaderIdx + 2;
    String cleartextBody = String.join("\r\n", lines.subList(bodyStartIdx, sigStartIdx)).trim();
    String sigBlock = String.join("\n", lines.subList(sigStartIdx, sigEndIdx + 1));

    try {
      PGPPublicKeyRingCollection keyRings = new PGPPublicKeyRingCollection(
          PGPUtil.getDecoderStream(new ByteArrayInputStream(publicKeyArmored.getBytes(StandardCharsets.UTF_8))),
          new JcaKeyFingerprintCalculator());

      JcaPGPObjectFactory sigFactory = new JcaPGPObjectFactory(
          PGPUtil.getDecoderStream(new ByteArrayInputStream(sigBlock.getBytes(StandardCharsets.UTF_8))));
      Object signatureObj = sigFactory.nextObject();
      if (!(signatureObj instanceof PGPSignatureList signatureList) || signatureList.isEmpty()) {
        throw new IllegalStateException("No PGP signature found");
      }

      PGPSignature signature = signatureList.get(0);
      long keyId = signature.getKeyID();
      PGPPublicKey publicKey = keyRings.getPublicKey(keyId);
      if (publicKey == null) {
        throw new IllegalStateException("Public key not found for keyId=" + Long.toHexString(keyId));
      }

      signature.init(new JcaPGPContentVerifierBuilderProvider().setProvider("BC"), publicKey);

      List<String> unescapedLines = cleartextBody.lines()
          .map(line -> line.startsWith("- ") ? line.substring(2) : line)
          .toList();
      byte[] dataToVerify = String.join("\r\n", unescapedLines).getBytes(StandardCharsets.UTF_8);
      signature.update(dataToVerify);

      long nowUnix = System.currentTimeMillis() / 1000L;
      long validSeconds = publicKey.getValidSeconds();
      long createdUnix = publicKey.getCreationTime().getTime() / 1000L;
      long expiryUnix = validSeconds > 0 ? createdUnix + validSeconds : 0L;
      boolean keyExpiredNow = expiryUnix > 0 && nowUnix > expiryUnix;
      boolean verified = signature.verify();

      System.out.println("{");
      System.out.println("  \"engine\": \"android-jvm-bouncycastle\",");
      System.out.println("  \"fixture\": \"" + signaturePath.getFileName() + "\",");
      System.out.println("  \"nowUnix\": " + nowUnix + ",");
      System.out.println("  \"keyIdHex\": \"" + Long.toHexString(keyId) + "\",");
      System.out.println("  \"keyCreatedAt\": \"" + new Date(createdUnix * 1000L) + "\",");
      System.out.println(
          "  \"keyExpiresAt\": \"" + (expiryUnix > 0 ? new Date(expiryUnix * 1000L).toString() : "never") + "\",");
      System.out.println("  \"keyExpiredNow\": " + keyExpiredNow + ",");
      System.out.println("  \"signatureCreationTime\": \"" + signature.getCreationTime() + "\",");
      System.out.println("  \"verifyPassed\": " + verified);
      System.out.println("}");
    } catch (Exception e) {
      System.out.println("{");
      System.out.println("  \"engine\": \"android-jvm-bouncycastle\",");
      System.out.println("  \"fixture\": \"" + signaturePath.getFileName() + "\",");
      System.out.println("  \"verifyPassed\": false,");
      System.out.println("  \"error\": \"" + e.getMessage().replace("\"", "\\\"") + "\"");
      System.out.println("}");
    }
  }
}
