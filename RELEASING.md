# Release procedure

1. Test the addon locally in WoW Forever.
2. Update AgarthaHall.toc, Core.lua, and the changelog/version consistently.
3. Sync only the addon source into this repository and review changes.
4. Run python scripts/package.py --tag vX.Y.Z
5. Commit and push source changes.
6. Tag the reviewed commit vX.Y.Z and push the tag. GitHub Actions builds and publishes the Forever ZIP.
7. Verify the release asset, then use WowUp to install/update.

No release is published just by editing a local file or making an untagged commit.
The crest at branding/AgarthaHall-crest.png is intended as the repository social preview. Upload it through GitHub Settings > Social preview (the image is not automatically selected from the repository).

Do not upload the surrounding WoW AddOns directory, WTF folder, saved settings or account data.
