enum HomeOwnerSavedTab { estimates, designs, assets }

const kHomeOwnerSavedTabArg = 'savedTab';

HomeOwnerSavedTab parseHomeOwnerSavedTab(String? raw) {
  switch (raw?.trim().toLowerCase()) {
    case 'designs':
      return HomeOwnerSavedTab.designs;
    case 'assets':
      return HomeOwnerSavedTab.assets;
    case 'estimates':
    default:
      return HomeOwnerSavedTab.estimates;
  }
}
