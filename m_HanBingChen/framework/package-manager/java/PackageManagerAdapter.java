/*
 * PackageManagerAdapter.java
 *
 * IPackageManager adapter that routes Android PackageManager queries to OH BMS.
 *
 * Installation path: AOSP PackageManager singleton replaced with this adapter
 * (similar to ActivityManagerAdapter pattern).
 *
 * Query flow:
 *   App -> PackageManager -> IPackageManager.Stub (this class) -> JNI -> OH BMS
 *        -> BundleInfo JSON -> PackageInfoBuilder -> Android PackageInfo -> App
 *
 * Tags:
 *   [BRIDGED] - Fully implemented, routes to BMS
 *   [STUB]    - Returns default/empty value (Phase 1)
 */
package adapter.packagemanager;

import android.content.ComponentName;
import android.content.Intent;
import android.content.pm.ActivityInfo;
import android.content.pm.ApplicationInfo;
import android.content.pm.IPackageManager;
import android.content.pm.PackageInfo;
import android.content.pm.ParceledListSlice;
import android.content.pm.dex.IArtManager;
import android.content.pm.ChangedPackages;
import android.content.pm.ModuleInfo;
import android.content.pm.PermissionInfo;
import android.content.pm.PermissionGroupInfo;
import android.content.pm.ProviderInfo;
import android.content.pm.ResolveInfo;
import android.content.pm.ServiceInfo;
import android.os.RemoteException;
import android.util.Log;

import adapter.activity.IntentWantConverter;
import adapter.packagemanager.PackageInfoBuilder;
import adapter.packagemanager.PermissionMapper;

import java.util.ArrayList;
import java.util.List;

public class PackageManagerAdapter extends IPackageManager.Stub {

    @Override
    public boolean[] canPackageQuery(String callerPackage, String[] targetPackages, int userId) {
        boolean[] r = new boolean[targetPackages != null ? targetPackages.length : 0];
        java.util.Arrays.fill(r, true);
        return r;
    }

    @Override
    public boolean waitForHandler(long timeoutMillis, boolean forBackgroundHandler) {
        return true;
    }

    @Override
    public void setKeepUninstalledPackages(java.util.List<String> packageNames) {
        // stub
    }

    @Override
    public void holdLock(android.os.IBinder token, int duration) {
        // stub
    }


    @Override
    public void makeUidVisible(int recipientAppId, int visibleUid) {
        
    }

    @Override
    public void makeProviderVisible(int recipientAppId, String visibleAuthority) {
        
    }

    @Override
    public boolean isAutoRevokeWhitelisted(String packageName) {
        return false;
    }

    @Override
    public List<String> getMimeGroup(String packageName, String group) {
        return null;
    }

    @Override
    public void setSplashScreenTheme(String packageName, String themeName, int userId) {
        
    }

    @Override
    public String getSplashScreenTheme(String packageName, int userId) {
        return null;
    }

    @Override
    public void setMimeGroup(String packageName, String group, List<String> mimeTypes) {
        
    }

    @Override
    public int checkUidPermission(String permName, int uid) {
        return 0;
    }

    @Override
    public void grantRuntimePermission(String packageName, String permissionName, int userId) {
        
    }

    @Override
    public void removePermission(String name) {
        
    }

    @Override
    public boolean addPermissionAsync(PermissionInfo info) {
        return false;
    }

    @Override
    public boolean addPermission(PermissionInfo info) {
        return false;
    }

    @Override
    public PermissionGroupInfo getPermissionGroupInfo(String name, int flags) {
        return null;
    }

    @Override
    public String[] getAppOpPermissionPackages(String permissionName, int userId) {
        return null;
    }

    @Override
    public android.content.IntentSender getLaunchIntentSenderForPackage(String packageName, String callingPackage, String featureId, int userId) {
        return null;
    }
    @Override
    public void requestPackageChecksums(String packageName, boolean includeSplits,
            int optional, int required, java.util.List trustedInstallers,
            android.content.pm.IOnChecksumsReadyListener onChecksumsReadyListener, int userId) {
        // stub
    }


    @Override
    public void notifyPackagesReplacedReceived(String[] packages) {
        
    }

    @Override
    public void setRuntimePermissionsVersion(int version, int userId) {
        
    }

    @Override
    public int getRuntimePermissionsVersion(int userId) {
        return 0;
    }

    @Override
    public ModuleInfo getModuleInfo(String packageName, int flags) {
        return null;
    }

    @Override
    public List<ModuleInfo> getInstalledModules(int flags) {
        return null;
    }

    @Override
    public void sendDeviceCustomizationReadyBroadcast() {
        
    }

    @Override
    public boolean isPackageStateProtected(String packageName, int userId) {
        return false;
    }

    @Override
    public String getIncidentReportApproverPackageName() {
        return null;
    }

    @Override
    public String getSetupWizardPackageName() {
        return null;
    }

    @Override
    public String getSystemCaptionsServicePackageName() {
        return null;
    }

    @Override
    public String getAppPredictionServicePackageName() {
        return null;
    }

    @Override
    public String getWellbeingPackageName() {
        return null;
    }

    @Override
    public String getRotationResolverPackageName() {
        return null;
    }

    @Override
    public String getAttentionServicePackageName() {
        return null;
    }

    @Override
    public String getSystemTextClassifierPackageName() {
        return null;
    }

    @Override
    public String getDefaultTextClassifierPackageName() {
        return null;
    }

    @Override
    public boolean hasUidSigningCertificate(int uid, byte[] signingCertificate, int flags) {
        return false;
    }

    @Override
    public boolean hasSigningCertificate(String packageName, byte[] signingCertificate, int flags) {
        return false;
    }

    @Override
    public CharSequence getHarmfulAppWarning(String packageName, int userId) {
        return null;
    }

    @Override
    public void setHarmfulAppWarning(String packageName, CharSequence warning, int userId) {
        
    }

    @Override
    public IArtManager getArtManager() {
        return null;
    }

    @Override
    public String getInstantAppAndroidId(String packageName, int userId) {
        return null;
    }

    @Override
    public ComponentName getInstantAppInstallerComponent() {
        return null;
    }

    @Override
    public ComponentName getInstantAppResolverSettingsComponent() {
        return null;
    }

    @Override
    public ComponentName getInstantAppResolverComponent() {
        return null;
    }

    @Override
    public void deletePreloadsFileCache() {
        
    }

    @Override
    public boolean canRequestPackageInstalls(String packageName, int userId) {
        return false;
    }

    @Override
    public ParceledListSlice getDeclaredSharedLibraries(String packageName, long flags, int userId) {
        return null;
    }

    @Override
    public ParceledListSlice getSharedLibraries(String packageName, long flags, int userId) {
        return null;
    }

    @Override
    public int getInstallReason(String packageName, int userId) {
        return 0;
    }

    @Override
    public String getSharedSystemSharedLibraryPackageName() {
        return null;
    }

    @Override
    public ChangedPackages getChangedPackages(int sequenceNumber, int userId) {
        return null;
    }

    @Override
    public boolean isPackageDeviceAdminOnAnyUser(String packageName) {
        return false;
    }


    @Override
    public String getServicesSystemSharedLibraryPackageName() {
        return null;
    }

    @Override
    public void setUpdateAvailable(String packageName, boolean updateAvaialble) {
        
    }

    @Override
    public boolean setRequiredForSystemUser(String packageName, boolean systemUserApp) {
        return false;
    }

    @Override
    public boolean isInstantApp(String packageName, int userId) {
        return false;
    }

    @Override
    public Bitmap getInstantAppIcon(String packageName, int userId) {
        return null;
    }

    @Override
    public boolean setInstantAppCookie(String packageName, byte[] cookie, int userId) {
        return false;
    }

    @Override
    public byte[] getInstantAppCookie(String packageName, int userId) {
        return null;
    }

    @Override
    public ParceledListSlice getInstantApps(int userId) {
        return null;
    }

    @Override
    public String getSdkSandboxPackageName() {
        return null;
    }

    @Override
    public String getPermissionControllerPackageName() {
        return null;
    }

    @Override
    public boolean isPackageSignedByKeySetExactly(String packageName, KeySet ks) {
        return false;
    }

    @Override
    public boolean isPackageSignedByKeySet(String packageName, KeySet ks) {
        return false;
    }

    @Override
    public KeySet getSigningKeySet(String packageName) {
        return null;
    }

    @Override
    public KeySet getKeySetByAlias(String packageName, String alias) {
        return null;
    }

    @Override
    public boolean getBlockUninstallForUser(String packageName, int userId) {
        return false;
    }

    @Override
    public boolean setBlockUninstallForUser(String packageName, boolean blockUninstall, int userId) {
        return false;
    }

    @Override
    public IPackageInstaller getPackageInstaller() {
        return null;
    }

    @Override
    public boolean setSystemAppInstallState(String packageName, boolean installed, int userId) {
        return false;
    }

    @Override
    public void setSystemAppHiddenUntilInstalled(String packageName, boolean hidden) {
        
    }

    @Override
    public boolean getApplicationHiddenSettingAsUser(String packageName, int userId) {
        return false;
    }

    @Override
    public boolean setApplicationHiddenSettingAsUser(String packageName, boolean hidden, int userId) {
        return false;
    }

    @Override
    public boolean isStorageLow() {
        return false;
    }

    @Override
    public boolean isDeviceUpgrading() {
        return false;
    }

    @Override
    public boolean isFirstBoot() {
        return false;
    }

    @Override
    public VerifierDeviceIdentity getVerifierDeviceIdentity() {
        return null;
    }

    @Override
    public ParceledListSlice getAllIntentFilters(String packageName) {
        return null;
    }

    @Override
    public ParceledListSlice getIntentFilterVerifications(String packageName) {
        return null;
    }

    @Override
    public boolean updateIntentVerificationStatus(String packageName, int status, int userId) {
        return false;
    }

    @Override
    public int getIntentVerificationStatus(String packageName, int userId) {
        return 0;
    }

    @Override
    public void verifyIntentFilter(int id, int verificationCode, List<String> failedDomains) {
        
    }

    @Override
    public interface IPackageManager { void checkPackageStartable(String packageName, int userId); @UnsupportedAppUsage(trackingBug = 171933273) boolean isPackageAvailable(String packageName, int userId); PackageInfo getPackageInfo(String packageName, long flags, int userId); PackageInfo getPackageInfoVersioned(VersionedPackage versionedPackage, long flags, int userId); int getPackageUid(String packageName, long flags, int userId); int[] getPackageGids(String packageName, long flags, int userId); @UnsupportedAppUsage String[] currentToCanonicalPackageNames(String[] names); @UnsupportedAppUsage String[] canonicalToCurrentPackageNames(String[] names); ApplicationInfo getApplicationInfo(String packageName, long flags, int userId); /** * @return the target SDK for the given package name, or -1 if it cannot be retrieved */ int getTargetSdkVersion(String packageName); ActivityInfo getActivityInfo(ComponentName className, long flags, int userId); boolean activitySupportsIntentAsUser(ComponentName className, Intent intent, String resolvedType, int userId); ActivityInfo getReceiverInfo(ComponentName className, long flags, int userId); ServiceInfo getServiceInfo(ComponentName className, long flags, int userId); ProviderInfo getProviderInfo(ComponentName className, long flags, int userId); boolean isProtectedBroadcast(String actionName); int checkSignatures(String pkg1, String pkg2, int userId); @UnsupportedAppUsage int checkUidSignatures(int uid1, int uid2); List<String> getAllPackages(); @UnsupportedAppUsage String[] getPackagesForUid(int uid); @UnsupportedAppUsage String getNameForUid(int uid); String[] getNamesForUids(int[] uids); @UnsupportedAppUsage int getUidForSharedUser(String sharedUserName); @UnsupportedAppUsage int getFlagsForUid(int uid); int getPrivateFlagsForUid(int uid); @UnsupportedAppUsage boolean isUidPrivileged(int uid); ResolveInfo resolveIntent(Intent intent, String resolvedType, long flags, int userId); ResolveInfo findPersistentPreferredActivity(Intent intent, int userId); boolean canForwardTo(Intent intent, String resolvedType, int sourceUserId, int targetUserId); ParceledListSlice queryIntentActivities(Intent intent, String resolvedType, long flags, int userId); ParceledListSlice queryIntentActivityOptions( ComponentName caller, Intent[] specifics, String[] specificTypes, Intent intent, String resolvedType, long flags, int userId); ParceledListSlice queryIntentReceivers(Intent intent, String resolvedType, long flags, int userId); ResolveInfo resolveService(Intent intent, String resolvedType, long flags, int userId); ParceledListSlice queryIntentServices(Intent intent, String resolvedType, long flags, int userId); ParceledListSlice queryIntentContentProviders(Intent intent, String resolvedType, long flags, int userId); /** * This implements getInstalledPackages via a "last returned row" * mechanism that is not exposed the API. This is to get around the IPC * limit that kicks when flags are included that bloat up the data * returned. */ ParceledListSlice getInstalledPackages(long flags, int userId); @nullable ParcelFileDescriptor getAppMetadataFd(String packageName, int userId); /** * This implements getPackagesHoldingPermissions via a "last returned row" * mechanism that is not exposed the API. This is to get around the IPC * limit that kicks when flags are included that bloat up the data * returned. */ ParceledListSlice getPackagesHoldingPermissions(String[] permissions, long flags, int userId); /** * This implements getInstalledApplications via a "last returned row" * mechanism that is not exposed the API. This is to get around the IPC * limit that kicks when flags are included that bloat up the data * returned. */ ParceledListSlice getInstalledApplications(long flags, int userId); /** * Retrieve all applications that are marked as persistent. * * @return A List<ApplicationInfo> containing one entry for each persistent *         application. */ ParceledListSlice getPersistentApplications(int flags); ProviderInfo resolveContentProvider(String name, long flags, int userId); /** * Retrieve sync information for all content providers. * * @param outNames Filled with a list of the root names of the content *                 providers that can sync. * @param outInfo Filled with a list of the ProviderInfo for each *                name 'outNames'. */ @UnsupportedAppUsage(maxTargetSdk = 30, trackingBug = 170729553) void querySyncProviders(List<String> outNames, List<ProviderInfo> outInfo); ParceledListSlice queryContentProviders( String processName, int uid, long flags, String metaDataKey); InstrumentationInfo getInstrumentationInfoAsUser( ComponentName className, int flags, int userId); ParceledListSlice queryInstrumentationAsUser( String targetPackage, int flags, int userId); void finishPackageInstall(int token, boolean didLaunch); @UnsupportedAppUsage void setInstallerPackageName(String targetPackage, String installerPackageName); void relinquishUpdateOwnership(String targetPackage); void setApplicationCategoryHint(String packageName, int categoryHint, String callerPackageName); /** @deprecated rawr, don't call AIDL methods directly! */ void deletePackageAsUser(String packageName, int versionCode, IPackageDeleteObserver observer, int userId, int flags); /** * Delete a package for a specific user. * * @param versionedPackage The package to delete. * @param observer a callback to use to notify when the package deletion finished. * @param userId the id of the user for whom to delete the package * @param flags - possible values: {@link #DELETE_KEEP_DATA} */ void deletePackageVersioned(VersionedPackage versionedPackage, IPackageDeleteObserver2 observer, int userId, int flags); /** * Delete a package for a specific user. * * @param versionedPackage The package to delete. * @param observer a callback to use to notify when the package deletion finished. * @param userId the id of the user for whom to delete the package */ void deleteExistingPackageAsUser(VersionedPackage versionedPackage, IPackageDeleteObserver2 observer, int userId); @UnsupportedAppUsage String getInstallerPackageName(String packageName); InstallSourceInfo getInstallSourceInfo(String packageName, int userId); void resetApplicationPreferences(int userId); @UnsupportedAppUsage ResolveInfo getLastChosenActivity(Intent intent, String resolvedType, int flags); @UnsupportedAppUsage void setLastChosenActivity(Intent intent, String resolvedType, int flags, IntentFilter filter, int match, ComponentName activity); void addPreferredActivity(IntentFilter filter, int match, ComponentName[] set, ComponentName activity, int userId, boolean removeExisting); @UnsupportedAppUsage void replacePreferredActivity(IntentFilter filter, int match, ComponentName[] set, ComponentName activity, int userId); @UnsupportedAppUsage void clearPackagePreferredActivities(String packageName); @UnsupportedAppUsage int getPreferredActivities(List<IntentFilter> outFilters, List<ComponentName> outActivities, String packageName); void addPersistentPreferredActivity(IntentFilter filter, ComponentName activity, int userId); void clearPackagePersistentPreferredActivities(String packageName, int userId); void clearPersistentPreferredActivity(IntentFilter filter, int userId); void addCrossProfileIntentFilter(IntentFilter intentFilter, String ownerPackage, int sourceUserId, int targetUserId, int flags); boolean removeCrossProfileIntentFilter(IntentFilter intentFilter, String ownerPackage, int sourceUserId, int targetUserId, int flags); void clearCrossProfileIntentFilters(int sourceUserId, String ownerPackage); String[] setDistractingPackageRestrictionsAsUser(String[] packageNames, int restrictionFlags, int userId); String[] setPackagesSuspendedAsUser(String[] packageNames, boolean suspended, PersistableBundle appExtras, PersistableBundle launcherExtras, SuspendDialogInfo dialogInfo, String callingPackage, int userId); String[] getUnsuspendablePackagesForUser(String[] packageNames, int userId); boolean isPackageSuspendedForUser(String packageName, int userId); Bundle getSuspendedPackageAppExtras(String packageName, int userId); /** * Backup/restore support - only the system uid may use these. */ byte[] getPreferredActivityBackup(int userId); void restorePreferredActivities(byte[] backup, int userId); byte[] getDefaultAppsBackup(int userId); void restoreDefaultApps(byte[] backup, int userId); byte[] getDomainVerificationBackup(int userId); void restoreDomainVerification(byte[] backup, int userId); /** * Report the set of 'Home' activity candidates, plus (if any) which of them * is the current "always use this one" setting. */ @UnsupportedAppUsage ComponentName getHomeActivities(List<ResolveInfo> outHomeCandidates); void setHomeActivity(ComponentName className, int userId); /** * Overrides the label and icon of the component specified by the component name. The component * must belong to the calling app. * * These changes will be reset on the next boot and whenever the package is updated. * * Only the app defined as com.android.internal.R.config_overrideComponentUiPackage is allowed * to call this. * * @param componentName The component name to override the label/icon of. * @param nonLocalizedLabel The label to be displayed. * @param icon The icon to be displayed. * @param userId The user id. */ void overrideLabelAndIcon(ComponentName componentName, String nonLocalizedLabel, int icon, int userId); /** * Restores the label and icon of the activity specified by the component name if either has * been overridden. The component must belong to the calling app. * * Only the app defined as com.android.internal.R.config_overrideComponentUiPackage is allowed * to call this. * * @param componentName The component name. * @param userId The user id. */ void restoreLabelAndIcon(ComponentName componentName, int userId); /** * As per {@link android.content.pm.PackageManager#setComponentEnabledSetting}. */ @UnsupportedAppUsage void setComponentEnabledSetting(ComponentName componentName, int newState, int flags, int userId, String callingPackage); /** * As per {@link android.content.pm.PackageManager#setComponentEnabledSettings}. */ void setComponentEnabledSettings(List<ComponentEnabledSetting> settings, int userId, String callingPackage); /** * As per {@link android.content.pm.PackageManager#getComponentEnabledSetting}. */ @UnsupportedAppUsage int getComponentEnabledSetting(ComponentName componentName, int userId); /** * As per {@link android.content.pm.PackageManager#setApplicationEnabledSetting}. */ @UnsupportedAppUsage void setApplicationEnabledSetting(String packageName, int newState, int flags, int userId, String callingPackage); /** * As per {@link android.content.pm.PackageManager#getApplicationEnabledSetting}. */ @UnsupportedAppUsage int getApplicationEnabledSetting(String packageName, int userId); /** * Logs process start information (including APK hash) to the security log. */ void logAppProcessStartIfNeeded(String packageName, String processName, int uid, String seinfo, String apkFile, int pid); /** * As per {@link android.content.pm.PackageManager#flushPackageRestrictionsAsUser}. */ void flushPackageRestrictionsAsUser(int userId); /** * Set whether the given package should be considered stopped, making * it not visible to implicit intents that filter stopped packages. */ @UnsupportedAppUsage void setPackageStoppedState(String packageName, boolean stopped, int userId); /** * Free storage by deleting LRU sorted list of cache files across * all applications. If the currently available free storage * on the device is greater than or equal to the requested * free storage, no cache files are cleared. If the currently * available storage on the device is less than the requested * free storage, some or all of the cache files across * all applications are deleted (based on last accessed time) * to increase the free storage space on the device to * the requested value. There is no guarantee that clearing all * the cache files from all applications will clear up * enough storage to achieve the desired value. * @param freeStorageSize The number of bytes of storage to be * freed by the system. Say if freeStorageSize is XX, * and the current free storage is YY, * if XX is less than YY, just return. if not free XX-YY number * of bytes if possible. * @param observer call back used to notify when * the operation is completed */ void freeStorageAndNotify(String volumeUuid, long freeStorageSize, int storageFlags, IPackageDataObserver observer); /** * Free storage by deleting LRU sorted list of cache files across * all applications. If the currently available free storage * on the device is greater than or equal to the requested * free storage, no cache files are cleared. If the currently * available storage on the device is less than the requested * free storage, some or all of the cache files across * all applications are deleted (based on last accessed time) * to increase the free storage space on the device to * the requested value. There is no guarantee that clearing all * the cache files from all applications will clear up * enough storage to achieve the desired value. * @param freeStorageSize The number of bytes of storage to be * freed by the system. Say if freeStorageSize is XX, * and the current free storage is YY, * if XX is less than YY, just return. if not free XX-YY number * of bytes if possible. * @param pi IntentSender call back used to * notify when the operation is completed.May be null * to indicate that no call back is desired. */ void freeStorage(String volumeUuid, long freeStorageSize, int storageFlags, IntentSender pi); /** * Delete all the cache files an applications cache directory * @param packageName The package name of the application whose cache * files need to be deleted * @param observer a callback used to notify when the deletion is finished. */ @UnsupportedAppUsage void deleteApplicationCacheFiles(String packageName, IPackageDataObserver observer); /** * Delete all the cache files an applications cache directory * @param packageName The package name of the application whose cache * files need to be deleted * @param userId the user to delete application cache for * @param observer a callback used to notify when the deletion is finished. */ void deleteApplicationCacheFilesAsUser(String packageName, int userId, IPackageDataObserver observer); /** * Clear the user data directory of an application. * @param packageName The package name of the application whose cache * files need to be deleted * @param observer a callback used to notify when the operation is completed. */ void clearApplicationUserData(String packageName, IPackageDataObserver observer, int userId); /** * Clear the profile data of an application. * @param packageName The package name of the application whose profile data * need to be deleted */ void clearApplicationProfileData(String packageName); /** * Get package statistics including the code, data and cache size for * an already installed package * @param packageName The package name of the application * @param userHandle Which user the size should be retrieved for * @param observer a callback to use to notify when the asynchronous * retrieval of information is complete. */ void getPackageSizeInfo(String packageName, int userHandle, IPackageStatsObserver observer); /** * Get a list of shared libraries that are available on the * system. */ @UnsupportedAppUsage String[] getSystemSharedLibraryNames(); /** * Get a list of features that are available on the * system. */ ParceledListSlice getSystemAvailableFeatures(); boolean hasSystemFeature(String name, int version); List<String> getInitialNonStoppedSystemPackages(); void enterSafeMode(); @UnsupportedAppUsage boolean isSafeMode(); @UnsupportedAppUsage boolean hasSystemUidErrors(); /** * Notify the package manager that a package is going to be used and why. * * See PackageManager.NOTIFY_PACKAGE_USE_* for reasons. */ oneway void notifyPackageUse(String packageName, int reason); /** * Notify the package manager that a list of dex files have been loaded. * * @param loadingPackageName the name of the package who performs the load * @param classLoaderContextMap a map from file paths to dex files that have been loaded to *     the class loader context that was used to load them. * @param loaderIsa the ISA of the loader process */ oneway void notifyDexLoad(String loadingPackageName, Map<String, String> classLoaderContextMap, String loaderIsa); /** * Register an application dex module with the package manager. * The package manager will keep track of the given module for future optimizations. * * Dex module optimizations will disable the classpath checking at runtime. The client bares * the responsibility to ensure that the static assumptions on classes the optimized code * hold at runtime (e.g. there's no duplicate classes the classpath). * * Note that the package manager already keeps track of dex modules loaded with * {@link dalvik.system.DexClassLoader} and {@link dalvik.system.PathClassLoader}. * This can be called for an eager registration. * * The call might take a while and the results will be posted on the main thread, using * the given callback. * * If the module is intended to be shared with other apps, make sure that the file * permissions allow for it. * If at registration time the permissions allow for others to read it, the module would * be marked as a shared module which might undergo a different optimization strategy. * (usually shared modules will generated larger optimizations artifacts, * taking more disk space). * * @param packageName the package name to which the dex module belongs * @param dexModulePath the absolute path of the dex module. * @param isSharedModule whether or not the module is intended to be used by other apps. * @param callback if not null, *   {@link android.content.pm.IDexModuleRegisterCallback.IDexModuleRegisterCallback#onDexModuleRegistered} *   will be called once the registration finishes. */ oneway void registerDexModule(String packageName, String dexModulePath, boolean isSharedModule, IDexModuleRegisterCallback callback); /** * Ask the package manager to perform a dex-opt with the given compiler filter. * * Note: exposed only for the shell command to allow moving packages explicitly to a *       definite state. */ boolean performDexOptMode(String packageName, boolean checkProfiles, String targetCompilerFilter, boolean force, boolean bootComplete, String splitName); /** * Ask the package manager to perform a dex-opt with the given compiler filter on the * secondary dex files belonging to the given package. * * Note: exposed only for the shell command to allow moving packages explicitly to a *       definite state. */ boolean performDexOptSecondary(String packageName, String targetCompilerFilter, boolean force); int getMoveStatus(int moveId); void registerMoveCallback(IPackageMoveObserver callback); void unregisterMoveCallback(IPackageMoveObserver callback); int movePackage(String packageName, String volumeUuid); int movePrimaryStorage(String volumeUuid); boolean setInstallLocation(int loc); @UnsupportedAppUsage int getInstallLocation(); int installExistingPackageAsUser(String packageName, int userId, int installFlags, int installReason, List<String> whiteListedPermissions); void verifyPendingInstall(int id, int verificationCode); void extendVerificationTimeout(int id, int verificationCodeAtTimeout, long millisecondsToDelay); /** @deprecated */ void verifyIntentFilter(int id, int verificationCode, List<String> failedDomains); /** @deprecated */ int getIntentVerificationStatus(String packageName, int userId); /** @deprecated */ boolean updateIntentVerificationStatus(String packageName, int status, int userId); /** @deprecated */ ParceledListSlice getIntentFilterVerifications(String packageName); ParceledListSlice getAllIntentFilters(String packageName); VerifierDeviceIdentity getVerifierDeviceIdentity(); boolean isFirstBoot(); boolean isDeviceUpgrading(); /** Reflects current DeviceStorageMonitorService state */ @UnsupportedAppUsage boolean isStorageLow(); @UnsupportedAppUsage boolean setApplicationHiddenSettingAsUser(String packageName, boolean hidden, int userId); boolean getApplicationHiddenSettingAsUser(String packageName, int userId); void setSystemAppHiddenUntilInstalled(String packageName, boolean hidden); boolean setSystemAppInstallState(String packageName, boolean installed, int userId); @UnsupportedAppUsage(maxTargetSdk = 30, trackingBug = 170729553) IPackageInstaller getPackageInstaller(); boolean setBlockUninstallForUser(String packageName, boolean blockUninstall, int userId); @UnsupportedAppUsage boolean getBlockUninstallForUser(String packageName, int userId); KeySet getKeySetByAlias(String packageName, String alias); KeySet getSigningKeySet(String packageName); boolean isPackageSignedByKeySet(String packageName, KeySet ks); boolean isPackageSignedByKeySetExactly(String packageName, KeySet ks); @UnsupportedAppUsage(maxTargetSdk = 30, trackingBug = 170729553) String getPermissionControllerPackageName(); String getSdkSandboxPackageName(); ParceledListSlice getInstantApps(int userId); byte[] getInstantAppCookie(String packageName, int userId); boolean setInstantAppCookie(String packageName, byte[] cookie, int userId); Bitmap getInstantAppIcon(String packageName, int userId); boolean isInstantApp(String packageName, int userId); boolean setRequiredForSystemUser(String packageName, boolean systemUserApp); /** * Sets whether or not an update is available. Ostensibly for instant apps * to force exteranl resolution. */ void setUpdateAvailable(String packageName, boolean updateAvaialble); @UnsupportedAppUsage(maxTargetSdk = 30, trackingBug = 170729553) String getServicesSystemSharedLibraryPackageName(); @UnsupportedAppUsage(maxTargetSdk = 30, trackingBug = 170729553) String getSharedSystemSharedLibraryPackageName(); ChangedPackages getChangedPackages(int sequenceNumber, int userId); boolean isPackageDeviceAdminOnAnyUser(String packageName); int getInstallReason(String packageName, int userId); ParceledListSlice getSharedLibraries(String packageName, long flags, int userId); ParceledListSlice getDeclaredSharedLibraries(String packageName, long flags, int userId); boolean canRequestPackageInstalls(String packageName, int userId); void deletePreloadsFileCache(); ComponentName getInstantAppResolverComponent(); ComponentName getInstantAppResolverSettingsComponent(); ComponentName getInstantAppInstallerComponent(); String getInstantAppAndroidId(String packageName, int userId); IArtManager getArtManager(); void setHarmfulAppWarning(String packageName, CharSequence warning, int userId); CharSequence getHarmfulAppWarning(String packageName, int userId); boolean hasSigningCertificate(String packageName, byte[] signingCertificate, int flags); boolean hasUidSigningCertificate(int uid, byte[] signingCertificate, int flags); String getDefaultTextClassifierPackageName(); String getSystemTextClassifierPackageName(); String getAttentionServicePackageName(); String getRotationResolverPackageName(); String getWellbeingPackageName(); String getAppPredictionServicePackageName(); String getSystemCaptionsServicePackageName(); String getSetupWizardPackageName(); String getIncidentReportApproverPackageName(); boolean isPackageStateProtected(String packageName, int userId); void sendDeviceCustomizationReadyBroadcast(); List<ModuleInfo> getInstalledModules(int flags); ModuleInfo getModuleInfo(String packageName, int flags); int getRuntimePermissionsVersion(int userId); void setRuntimePermissionsVersion(int version, int userId); void notifyPackagesReplacedReceived(String[] packages); void requestPackageChecksums(String packageName, boolean includeSplits, int optional, int required, List trustedInstallers, IOnChecksumsReadyListener onChecksumsReadyListener, int userId); IntentSender getLaunchIntentSenderForPackage(String packageName, String callingPackage, String featureId, int userId); //------------------------------------------------------------------------ // // The following binder interfaces have been moved to IPermissionManager // //------------------------------------------------------------------------ //------------------------------------------------------------------------ // We need to keep these IPackageManager for app compatibility //------------------------------------------------------------------------ @UnsupportedAppUsage(maxTargetSdk = 30, trackingBug = 170729553) String[] getAppOpPermissionPackages(String permissionName, int userId); @UnsupportedAppUsage PermissionGroupInfo getPermissionGroupInfo(String name, int flags); @UnsupportedAppUsage boolean addPermission(PermissionInfo info); @UnsupportedAppUsage boolean addPermissionAsync(PermissionInfo info); @UnsupportedAppUsage void removePermission(String name); @UnsupportedAppUsage(maxTargetSdk = 30, trackingBug = 170729553) int checkPermission(String permName, String pkgName, int userId); @UnsupportedAppUsage(maxTargetSdk = 30, trackingBug = 170729553) void grantRuntimePermission(String packageName, String permissionName, int userId); //------------------------------------------------------------------------ // We need to keep these IPackageManager for convenience splitting // the permission manager. This should be cleaned up, but, will require // a large change that modifies many repos. //------------------------------------------------------------------------ int checkUidPermission(String permName, int uid); void setMimeGroup(String packageName, String group, List<String> mimeTypes); String getSplashScreenTheme(String packageName, int userId); void setSplashScreenTheme(String packageName, String themeName, int userId); List<String> getMimeGroup(String packageName, String group); boolean isAutoRevokeWhitelisted(String packageName); void makeProviderVisible(int recipientAppId, String visibleAuthority); @JavaPassthrough(annotation = "@android.annotation.RequiresPermission(android.Manifest" + ".permission.MAKE_UID_VISIBLE)") void makeUidVisible(int recipientAppId, int visibleUid); IBinder getHoldLockToken(); void holdLock(IBinder token, int durationMs); PackageManager.Property getPropertyAsUser(String propertyName, String packageName, String className, int userId); ParceledListSlice queryProperty(String propertyName, int componentType); void setKeepUninstalledPackages(List<String> packageList); boolean[] canPackageQuery(String sourcePackageName, String[] targetPackageNames, int userId); boolean waitForHandler(long timeoutMillis, boolean forBackgroundHandler) {
        return null;
    }
    @Override
    public android.os.IBinder getHoldLockToken() {
        return null;
    }

    @Override
    public android.content.pm.PackageManager.Property getPropertyAsUser(String propertyName, String packageName, String className, int userId) {
        return null;
    }

    @Override
    public android.content.pm.ParceledListSlice queryProperty(String propertyName, int componentType) {
        return new android.content.pm.ParceledListSlice(java.util.Collections.emptyList());
    }

    private static final String TAG = "OH_PMAdapter";

    // ========================================================================
    // JNI native methods — each calls OH BMS via JNI
    // ========================================================================

    /**
     * Query BMS.GetBundleInfo(bundleName, flags).
     * Returns BundleInfo as JSON string.
     */
    private static native String nativeGetBundleInfo(String bundleName, int flags);

    /**
     * Query BMS.GetApplicationInfo(bundleName, flags).
     * Returns ApplicationInfo as JSON string.
     */
    private static native String nativeGetApplicationInfo(String bundleName, int flags);

    /**
     * Query BMS.GetBundleInfos(flags).
     * Returns JSON array of BundleInfo strings.
     */
    private static native String nativeGetAllBundleInfos(int flags);

    /**
     * Query BMS.QueryAbilityInfos(want, flags).
     * Returns JSON array of AbilityInfo.
     */
    private static native String nativeQueryAbilityInfos(String wantJson, int flags);

    /**
     * Query BMS.GetUidByBundleName(bundleName).
     * Returns UID, or -1 if not found.
     */
    private static native int nativeGetUidByBundleName(String bundleName);

    /**
     * Query BMS.CheckPermission(bundleName, permission).
     * Returns 0 for granted, -1 for denied.
     */
    private static native int nativeCheckPermission(String bundleName, String permission);

    // ========================================================================
    // Category 1: Package Info Queries
    // ========================================================================

    /**
     * [BRIDGED] getPackageInfo -> BMS.GetBundleInfo
     */
    @Override
    public PackageInfo getPackageInfo(String packageName, long flags, int userId) {
        logBridged("getPackageInfo", packageName);
        String json = nativeGetBundleInfo(packageName, (int) flags);
        if (json == null || json.isEmpty()) {
            Log.w(TAG, "getPackageInfo: not found: " + packageName);
            return null;
        }
        return PackageInfoBuilder.fromBundleInfo(json);
    }

    /**
     * [BRIDGED] getApplicationInfo -> BMS.GetApplicationInfo
     */
    @Override
    public ApplicationInfo getApplicationInfo(String packageName, long flags, int userId) {
        logBridged("getApplicationInfo", packageName);
        String json = nativeGetApplicationInfo(packageName, (int) flags);
        if (json == null || json.isEmpty()) {
            return null;
        }
        PackageInfo pi = PackageInfoBuilder.fromBundleInfo(json);
        return pi != null ? pi.applicationInfo : null;
    }

    /**
     * [BRIDGED] getInstalledPackages -> BMS.GetBundleInfos
     */
    @Override
    public ParceledListSlice<PackageInfo> getInstalledPackages(long flags, int userId) {
        logBridged("getInstalledPackages", "flags=" + flags);
        String json = nativeGetAllBundleInfos((int) flags);
        List<PackageInfo> result = new ArrayList<>();
        if (json == null || json.isEmpty()) {
            return new ParceledListSlice<>(result);
        }

        try {
            org.json.JSONArray array = new org.json.JSONArray(json);
            for (int i = 0; i < array.length(); i++) {
                String bundleJson = array.getString(i);
                PackageInfo pi = PackageInfoBuilder.fromBundleInfo(bundleJson);
                if (pi != null) {
                    result.add(pi);
                }
            }
        } catch (org.json.JSONException e) {
            Log.e(TAG, "getInstalledPackages: JSON parse error", e);
        }

        return new ParceledListSlice<>(result);
    }

    // ========================================================================
    // Category 2: Component Queries
    // ========================================================================

    /**
     * [BRIDGED] getActivityInfo -> BMS.QueryAbilityInfo
     */
    @Override
    public ActivityInfo getActivityInfo(ComponentName component, long flags, int userId) {
        logBridged("getActivityInfo", component.flattenToShortString());
        // Convert ComponentName to Want-style query
        IntentWantConverter.WantParams want = new IntentWantConverter.WantParams();
        want.bundleName = component.getPackageName();
        want.abilityName = IntentWantConverter.abilityNameToClassName(component.getClassName());
        // Actually we need class->ability name conversion
        String abilityName = component.getClassName();
        int lastDot = abilityName.lastIndexOf('.');
        if (lastDot >= 0) {
            abilityName = abilityName.substring(lastDot + 1);
        }
        abilityName += "Ability";

        String wantJson = "{\"bundleName\":\"" + component.getPackageName()
                + "\",\"abilityName\":\"" + abilityName + "\"}";
        String json = nativeQueryAbilityInfos(wantJson, (int) flags);
        if (json == null || json.isEmpty()) {
            return null;
        }

        try {
            org.json.JSONArray array = new org.json.JSONArray(json);
            if (array.length() > 0) {
                org.json.JSONObject abilityJson = array.getJSONObject(0);
                ActivityInfo ai = new ActivityInfo();
                ai.name = IntentWantConverter.abilityNameToClassName(
                    component.getPackageName(), abilityJson.getString("name"));
                ai.packageName = component.getPackageName();
                ai.exported = abilityJson.optBoolean("visible", false);
                return ai;
            }
        } catch (org.json.JSONException e) {
            Log.e(TAG, "getActivityInfo: parse error", e);
        }
        return null;
    }

    /**
     * [BRIDGED] resolveIntent -> BMS.QueryAbilityInfos
     */
    @Override
    public ResolveInfo resolveIntent(Intent intent, String resolvedType, long flags, int userId) {
        logBridged("resolveIntent", intent.toString());
        List<ResolveInfo> results = queryIntentActivities(intent, resolvedType, flags, userId).getList();
        if (results != null && !results.isEmpty()) {
            return results.get(0);
        }
        return null;
    }

    /**
     * [BRIDGED] queryIntentActivities -> BMS.QueryAbilityInfos
     */
    @Override
    public ParceledListSlice<ResolveInfo> queryIntentActivities(Intent intent, String resolvedType,
                                                     long flags, int userId) {
        logBridged("queryIntentActivities", intent.toString());
        IntentWantConverter.WantParams want = IntentWantConverter.intentToWant(intent);
        String wantJson = buildWantJson(want);
        String json = nativeQueryAbilityInfos(wantJson, (int) flags);

        List<ResolveInfo> result = new ArrayList<>();
        if (json == null || json.isEmpty()) {
            return new ParceledListSlice<>(result);
        }

        try {
            org.json.JSONArray array = new org.json.JSONArray(json);
            for (int i = 0; i < array.length(); i++) {
                org.json.JSONObject abilityJson = array.getJSONObject(i);
                ResolveInfo ri = new ResolveInfo();
                ri.activityInfo = new ActivityInfo();
                String bundleName = abilityJson.optString("bundleName", "");
                ri.activityInfo.name = IntentWantConverter.abilityNameToClassName(
                    bundleName, abilityJson.getString("name"));
                ri.activityInfo.packageName = bundleName;
                ri.activityInfo.exported = abilityJson.optBoolean("visible", false);
                result.add(ri);
            }
        } catch (org.json.JSONException e) {
            Log.e(TAG, "queryIntentActivities: parse error", e);
        }

        return new ParceledListSlice<>(result);
    }

    // ========================================================================
    // Category 3: Permission Queries
    // ========================================================================

    /**
     * [BRIDGED] checkPermission -> AccessTokenKit.VerifyPermission
     */
    @Override
    public int checkPermission(String permName, String pkgName, int userId) {
        logBridged("checkPermission", permName + " for " + pkgName);
        String ohPermission = PermissionMapper.mapToOH(permName);
        return nativeCheckPermission(pkgName, ohPermission);
    }

    /**
     * [BRIDGED] getPackageUid -> BMS.GetUidByBundleName
     */
    @Override
    public int getPackageUid(String packageName, long flags, int userId) {
        logBridged("getPackageUid", packageName);
        return nativeGetUidByBundleName(packageName);
    }

    /**
     * [STUB] checkSignatures
     */
    @Override
    public int checkSignatures(String pkg1, String pkg2, int userId) {
        logStub("checkSignatures", pkg1 + " vs " + pkg2);
        return 0;  // SIGNATURE_MATCH
    }

    // ========================================================================
    // Category 4: Feature Queries
    // ========================================================================

    /**
     * [STUB] hasSystemFeature
     */
    @Override
    public boolean hasSystemFeature(String name, int version) {
        logStub("hasSystemFeature", name);
        // Phase 1: report common features as available
        switch (name) {
            case "android.hardware.touchscreen":
            case "android.hardware.wifi":
            case "android.hardware.bluetooth":
            case "android.hardware.camera":
            case "android.hardware.screen.portrait":
            case "android.hardware.screen.landscape":
                return true;
            default:
                return false;
        }
    }

    // ========================================================================
    // Utility Methods
    // ========================================================================

    private String buildWantJson(IntentWantConverter.WantParams want) {
        StringBuilder sb = new StringBuilder("{");
        if (want.bundleName != null) {
            sb.append("\"bundleName\":\"").append(want.bundleName).append("\",");
        }
        if (want.abilityName != null) {
            sb.append("\"abilityName\":\"").append(want.abilityName).append("\",");
        }
        if (want.action != null) {
            sb.append("\"action\":\"").append(want.action).append("\",");
        }
        if (want.uri != null) {
            sb.append("\"uri\":\"").append(want.uri).append("\",");
        }
        // Remove trailing comma
        if (sb.charAt(sb.length() - 1) == ',') {
            sb.setLength(sb.length() - 1);
        }
        sb.append("}");
        return sb.toString();
    }

    private void logBridged(String method, String detail) {
        Log.d(TAG, "[BRIDGED] " + method + ": " + detail);
    }

    private void logStub(String method, String detail) {
        Log.d(TAG, "[STUB] " + method + ": " + detail);
    }
}
