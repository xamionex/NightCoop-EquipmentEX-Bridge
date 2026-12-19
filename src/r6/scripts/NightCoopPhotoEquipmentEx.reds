module EquipmentEx

// NightCoop clones these records at runtime. Ensure its clones inherit EVERY
// installed extra slot even when E-EX's display-name/template heuristic skips
// them. The normal partner body is cloned from Player_Puppet_Base too; its
// Mask and Wreath EEX slots share AttachmentSlots.Eyes, so both need their own
// extra slot on that clone.
public class NightCoopPhotoExtraSlotRegistration extends ScriptableTweak {
    protected func OnApply() -> Void {
        let batch = TweakDBManager.StartBatch();
        for recordID in [
            t"Character.TPP_Player_Cutscene_Female",
            t"Character.TPP_Player_Cutscene_Male",
            t"Character.Player_Puppet_Base",
            t"Character.Player_Puppet_Photomode"
        ] {
            let slots = TweakDBInterface.GetForeignKeyArray(recordID + t".attachmentSlots");
            // A record without the chest slot is not a player body; never
            // replace its attachment list with only outfit slots.
            if ArrayContains(slots, t"AttachmentSlots.Chest") {
                for extra in OutfitConfig.OutfitSlots() {
                    if !ArrayContains(slots, extra.slotID) { ArrayPush(slots, extra.slotID); }
                }
                batch.SetFlat(recordID + t".attachmentSlots", slots);
                batch.UpdateRecord(recordID);
            }
        }
        batch.Commit();
    }
}

@addMethod(GameObject)
public final func NightCoopPhotoIdentity() -> String {
    let puppet = this as ScriptedPuppet;
    if !IsDefined(puppet) { return "not a scripted puppet"; }
    let record = puppet.GetRecord();
    if !IsDefined(record) { return "waiting: no character record"; }
    return s"record=\(TDBID.ToStringDEBUG(record.GetRecordID())); template=\(ResRef.ToString(this.GetTemplatePath()))";
}

@addField(GameObject)
private let m_nightCoopReceivedPhotoBody: Bool;

@addMethod(GameObject)
public final func NightCoopMarkReceivedPhotoBody() {
    this.m_nightCoopReceivedPhotoBody = true;
}

@addMethod(GameObject)
public final func NightCoopIsReceivedPhotoBody() -> Bool {
    return this.m_nightCoopReceivedPhotoBody;
}

@addMethod(GameObject)
public final func NightCoopIsReceivedPhoto() -> Bool {
    if this.m_nightCoopReceivedPhotoBody { return true; }
    if !IsDefined(this as NPCPuppet) { return false; }
    let localMain = GameInstance.GetPlayerSystem(this.GetGame()).GetLocalPlayerMainGameObject();
    if IsDefined(localMain) && Equals(localMain.GetEntityID(), this.GetEntityID()) { return false; }
    let localPhoto = GameInstance.GetPlayerSystem(this.GetGame()).GetPhotoPuppet();
    if IsDefined(localPhoto) && Equals(localPhoto.GetEntityID(), this.GetEntityID()) {
        return false;
    }
    let puppet = this as ScriptedPuppet;
    let record = puppet.GetRecord();
    if !IsDefined(record) || Equals(record.GetRecordID(), t"Character.Player_Puppet_Photomode") {
        return false;
    }
    // Native-created TweakDB records need not have registered DEBUG names.
    // Compare resource hashes instead of relying on their printable names.
    let template = this.GetTemplatePath();
    if !Equals(template, r"base\\characters\\entities\\player\\photo_mode\\player_wa_photomode.ent")
        && !Equals(template, r"base\\characters\\entities\\player\\photo_mode\\player_ma_photomode.ent") {
        return false;
    }
    for component in this.GetComponents() {
        if IsDefined(component as PhotoModePlayerEntityComponent) { return true; }
    }
    return false;
}

// Receiver only: inspect the LIVE actor's record and photo component directly.
// Never reads the viewer's saved outfit parts and never modifies item records.
@addMethod(GameObject)
public final func NightCoopRepairPhotoExtraSlots() -> String {
    if !this.NightCoopIsReceivedPhoto() {
        return "skipped: not a NightCoop remote photo actor";
    }
    let puppet = this as NPCPuppet;
    if !IsDefined(puppet) {
        return "skipped: not a photo NPC";
    }

    let isPhoto = false;
    for component in this.GetComponents() {
        if IsDefined(component as PhotoModePlayerEntityComponent) {
            isPhoto = true;
            break;
        }
    }
    if !isPhoto {
        return "skipped: no photo component";
    }

    let playerSystem = GameInstance.GetPlayerSystem(this.GetGame());
    let localPhoto = playerSystem.GetPhotoPuppet();
    if IsDefined(localPhoto) && Equals(localPhoto.GetEntityID(), this.GetEntityID()) {
        return "skipped: viewer's own photo actor";
    }

    let outfit = OutfitSystem.GetInstance(this.GetGame());
    if !IsDefined(outfit) {
        return "skipped: Equipment-EX unavailable";
    }
    let extraSlots = outfit.GetOutfitSlots();
    let recordSlots = TweakDBInterface.GetForeignKeyArray(puppet.GetRecord().GetRecordID() + t".attachmentSlots");
    let registered = 0;
    for slot in extraSlots {
        if ArrayContains(recordSlots, slot) { registered += 1; }
    }
    let transactions = GameInstance.GetTransactionSystem(this.GetGame());
    let inventory: array<wref<gameItemData>>;
    if !transactions.GetItemList(this, inventory) {
        return "waiting: received actor inventory unavailable";
    }

    let mapped = 0;
    let correct = 0;
    let restored = 0;
    let overflow = 0;
    let conflicts = 0;
    let failed = 0;
    let reservedSlots: array<TweakDBID>;
    for data in inventory {
        if IsDefined(data) {
            let placement = TweakDBInterface.GetForeignKeyArray(ItemID.GetTDBID(data.GetID()) + t".placementSlots");
            if ArraySize(placement) > 0 && ArrayContains(extraSlots, ArrayLast(placement)) {
                ArrayPush(reservedSlots, ArrayLast(placement));
            }
        }
    }
    for data in inventory {
        if IsDefined(data) {
            let result = this.NightCoopRepairPhotoExtraItem(data.GetID(), extraSlots, reservedSlots);
            if result > 0 { mapped += 1; }
            if result == 1 { correct += 1; }
            if result == 2 { restored += 1; }
            if result == 3 { conflicts += 1; }
            if result == 4 { failed += 1; }
            if result == 5 { overflow += 1; }
        }
    }
    return s"EX slots \(ArraySize(extraSlots)); actor record registers \(registered); inventory \(ArraySize(inventory)); mapped \(mapped); correct \(correct); restored \(restored); overflow \(overflow); conflicts \(conflicts); failed \(failed)";
}

@addMethod(GameObject)
public final func NightCoopPhotoInventoryReport() -> String {
    if !this.NightCoopIsReceivedPhoto() { return "excluded"; }
    let transactions = GameInstance.GetTransactionSystem(this.GetGame());
    let inventory: array<wref<gameItemData>>;
    let report = "";
    transactions.GetItemList(this, inventory);
    let extraSlots = OutfitSystem.GetInstance(this.GetGame()).GetOutfitSlots();
    for data in inventory {
        if IsDefined(data) {
            let itemID = data.GetID();
            let itemName = TDBID.ToStringDEBUG(ItemID.GetTDBID(itemID));
            let equipped = "none";
            let placements = "";
            for slot in TweakDBInterface.GetForeignKeyArray(ItemID.GetTDBID(itemID) + t".placementSlots") {
                placements += s"\(TDBID.ToStringDEBUG(slot)),";
            }
            for slot in extraSlots {
                let item = transactions.GetItemInSlot(this, slot);
                if IsDefined(item) && Equals(item.GetItemID(), itemID) {
                    equipped = s"\(TDBID.ToStringDEBUG(slot)) components=\(ArraySize(item.GetComponents())) visualAttached=\(item.IsVisualSpawnAttached())";
                }
            }
            report += s"[\(itemName) EX=\(equipped) targets=\(placements)] ";
        }
    }
    return report;
}

@addMethod(GameObject)
private final func NightCoopRepairPhotoExtraItem(itemID: ItemID, extraSlots: array<TweakDBID>, reservedSlots: array<TweakDBID>) -> Int32 {
    let recordID = ItemID.GetTDBID(itemID);
    if !IsDefined(TweakDBInterface.GetClothingRecord(recordID)) { return 0; }
    let supportedSlots = TweakDBInterface.GetForeignKeyArray(recordID + t".placementSlots");
    if ArraySize(supportedSlots) == 0 { return 0; }
    // Equipment-EX itself selects the LAST placement slot (GetItemSlot).
    let extraSlot = ArrayLast(supportedSlots);
    if !ArrayContains(extraSlots, extraSlot) { return 0; }
    let transactions = GameInstance.GetTransactionSystem(this.GetGame());
    // Already displayed in any extra slot, including one allocated on an earlier pass.
    for slot in extraSlots {
        let existing = transactions.GetItemInSlot(this, slot);
        if IsDefined(existing) && Equals(existing.GetItemID(), itemID) { return 1; }
    }
    let usedOverflow = false;
    let current = transactions.GetItemInSlot(this, extraSlot);
    if IsDefined(current) {
        let substitute = this.NightCoopFindPhotoExtraSlot(extraSlot, extraSlots, reservedSlots);
        if !TDBID.IsValid(substitute) { return 3; }
        extraSlot = substitute;
        usedOverflow = true;
    }

    let previousSlot = TDBID.None();
    for slot in supportedSlots {
        if NotEquals(slot, extraSlot) {
            let previous = transactions.GetItemInSlot(this, slot);
            if IsDefined(previous) && Equals(previous.GetItemID(), itemID) {
                previousSlot = slot;
                break;
            }
        }
    }
    if TDBID.IsValid(previousSlot) {
        transactions.RemoveItemFromSlot(this, previousSlot);
    }
    // Keep the FULL received preview ItemID, including instance fields.
    if transactions.AddItemToSlot(this, extraSlot, itemID, true) { return usedOverflow ? 5 : 2; }
    if TDBID.IsValid(previousSlot) {
        transactions.AddItemToSlot(this, previousSlot, itemID, true);
    }
    return 4;
}

@addMethod(GameObject)
private final func NightCoopFindPhotoExtraSlot(preferred: TweakDBID, extraSlots: array<TweakDBID>, reserved: array<TweakDBID>) -> TweakDBID {
    let transactions = GameInstance.GetTransactionSystem(this.GetGame());
    let parent = FromVariant<TweakDBID>(TweakDBInterface.GetFlat(preferred + t".parentSlot"));
    let dependencies = TweakDBInterface.GetForeignKeyArray(preferred + t".dependencySlots");
    for candidate in extraSlots {
        if !ArrayContains(reserved, candidate) && !IsDefined(transactions.GetItemInSlot(this, candidate)) {
            let candidateParent = FromVariant<TweakDBID>(TweakDBInterface.GetFlat(candidate + t".parentSlot"));
            let candidateDependencies = TweakDBInterface.GetForeignKeyArray(candidate + t".dependencySlots");
            let matches = Equals(parent, candidateParent) && ArraySize(dependencies) == ArraySize(candidateDependencies);
            for dependency in dependencies {
                if !ArrayContains(candidateDependencies, dependency) { matches = false; }
            }
            if matches { return candidate; }
        }
    }
    return TDBID.None();
}


// v5 SDK bridge: transmit only the source player's configured EX placement.
@addMethod(GameObject)
public final func NightCoopPhotoConfiguredSlots() -> array<TweakDBID> {
    let result: array<TweakDBID>;
    let localPlayer = GameInstance.GetPlayerSystem(this.GetGame()).GetLocalPlayerMainGameObject();
    if !IsDefined(localPlayer) || NotEquals(localPlayer.GetEntityID(), this.GetEntityID()) { return result; }
    let outfit = OutfitSystem.GetInstance(this.GetGame());
    if !IsDefined(outfit) || !outfit.IsActive() { return result; }
    for slot in outfit.GetOutfitSlots() {
        let item = NightCoopReadConfiguredItemFor(outfit, slot);
        if ItemID.IsValid(item) && IsDefined(TweakDBInterface.GetClothingRecord(ItemID.GetTDBID(item))) {
            ArrayPush(result, slot);
            ArrayPush(result, ItemID.GetTDBID(item));
        }
    }
    return result;
}

@addMethod(GameObject)
public final func NightCoopPhotoConfiguredSlotsFromPhoto() -> array<TweakDBID> {
    let result: array<TweakDBID>;
    let localPlayer = GameInstance.GetPlayerSystem(this.GetGame()).GetLocalPlayerMainGameObject();
    if !IsDefined(localPlayer) || NotEquals(localPlayer.GetEntityID(), this.GetEntityID()) { return result; }
    let outfit = OutfitSystem.GetInstance(this.GetGame());
    if !IsDefined(outfit) || !outfit.IsActive() { return result; }
    let transactions = GameInstance.GetTransactionSystem(this.GetGame());
    let photo = GameInstance.GetPlayerSystem(this.GetGame()).GetPhotoPuppet();
    if IsDefined(photo) {
        for slot in outfit.GetOutfitSlots() {
            let data = transactions.GetItemInSlot(photo, slot);
            if IsDefined(data) {
                let itemID = data.GetItemID();
                if ItemID.IsValid(itemID) && IsDefined(TweakDBInterface.GetClothingRecord(ItemID.GetTDBID(itemID))) {
                    ArrayPush(result, slot);
                    ArrayPush(result, ItemID.GetTDBID(itemID));
                }
            }
        }
        // The photo puppet is the source of truth even when every managed slot
        // is empty: an intentionally empty outfit must clear the partner too.
        // The normal-player fallback is only for when there is no photo puppet.
        return result;
    }
    return this.NightCoopPhotoConfiguredSlots();
}

@addMethod(GameObject)
public final func NightCoopPhotoMatchSlots(snapshot: array<TweakDBID>) -> Int32 {
    if !this.NightCoopIsReceivedPhoto() { return -1; }
    let inventory: array<wref<gameItemData>>;
    let transactions = GameInstance.GetTransactionSystem(this.GetGame());
    if !transactions.GetItemList(this, inventory) { return -1; }
    let matches = 0;
    let i = 1;
    while i < ArraySize(snapshot) {
        for data in inventory {
            if IsDefined(data) && Equals(ItemID.GetTDBID(data.GetID()), snapshot[i]) {
                matches += 1;
                break;
            }
        }
        i += 2;
    }
    return matches;
}

@addField(GameObject)
private let m_nightCoopPhotoRefreshed: array<ItemID>;

@addField(GameObject)
private let m_nightCoopPhotoPreviousSlots: array<TweakDBID>;

@addField(GameObject)
private let m_nightCoopPhotoPreviousRecords: array<TweakDBID>;

@addField(GameObject)
private let m_nightCoopPhotoSourceHeadRecord: TweakDBID;

@addField(GameObject)
private let m_nightCoopPhotoSourceHeadAppearance: CName;

@addField(GameObject)
private let m_nightCoopPhotoAppearances: array<ref<NightCoopPhotoAppearanceState>>;

public class NightCoopPhotoAppearanceState extends IScriptable {
    public let slot: TweakDBID;
    public let item: ItemID;
    public let target: CName;
}

// One frame after a settled apply, then every 100 ms for up to ~0.6 s. The
// transaction system does not resolve newly added headwear in the same frame,
// so the first refresh can spawn it in FPP. The retries catch the items as
// soon as they are readable and set TPP before the next two-second pass.
public class NightCoopPhotoHeadwearRefresh extends DelayCallback {
    private let m_actor: wref<GameObject>;
    private let m_tries: Int32;
    public static func Create(actor: wref<GameObject>, opt tries: Int32) -> ref<NightCoopPhotoHeadwearRefresh> {
        let callback = new NightCoopPhotoHeadwearRefresh();
        callback.m_actor = actor;
        callback.m_tries = tries;
        return callback;
    }
    public func Call() {
        let actor = this.m_actor;
        if !IsDefined(actor) || !actor.NightCoopIsReceivedPhoto() { return; }
        actor.NightCoopPhotoRefreshHeadwear();
        if this.m_tries < 6 {
            GameInstance.GetDelaySystem(actor.GetGame()).DelayCallback(NightCoopPhotoHeadwearRefresh.Create(actor, this.m_tries + 1), 0.1, false);
        }
    }
}

// v5.6: pose edits can rebuild visuals without replacing the NPC or ItemIDs.
// Called only after a routed peer's debounced photo-edit notification. The next
// normal exact-slot pass rebuilds its known attachments once for this revision.
@addMethod(GameObject)
public final func NightCoopPhotoInvalidateAttachments() -> Bool {
    if !this.NightCoopIsReceivedPhoto() { return false; }
    ArrayClear(this.m_nightCoopPhotoRefreshed);
    for state in this.m_nightCoopPhotoProxies { state.submitted = false; }
    return true;
}

@if(ModuleExists("WEAVE"))
private func NightCoopPhotoRepairHead(owner: ref<GameObject>, equipmentData: ref<EquipmentSystemPlayerData>, transactions: ref<TransactionSystem>) {
    equipmentData.UnlockVisualChanges();
    equipmentData.HideItem(gamedataEquipmentArea.Head, false);
    equipmentData.UnequipVisuals(gamedataEquipmentArea.Head);
    equipmentData.LockVisualChanges();
    transactions.RefreshAttachment(owner, t"AttachmentSlots.Head");
}

@if(!ModuleExists("WEAVE"))
private func NightCoopPhotoRepairHead(owner: ref<GameObject>, equipmentData: ref<EquipmentSystemPlayerData>, transactions: ref<TransactionSystem>) {
}

@addMethod(GameObject)
public final func NightCoopPhotoRepairMeshes() -> String {
    let total = 0;
    let enabled = 0;
    for component in this.GetComponents() {
        let handled = false;
        let skinned = component as entSkinnedMeshComponent;
        if IsDefined(skinned) {
            total += 1;
            if !skinned.isEnabled { skinned.isEnabled = true; }
            if skinned.isEnabled { enabled += 1; }
            handled = true;
        }
        if !handled {
            let morph = component as entMorphTargetSkinnedMeshComponent;
            if IsDefined(morph) {
                total += 1;
                if !morph.isEnabled { morph.isEnabled = true; }
                if morph.isEnabled { enabled += 1; }
            }
        }
    }
    return s"\(enabled)/\(total)";
}

// v5.7: NightCoop's native photo-double wardrobe appends '&TPP' to the head,
// headwear and body item appearances so the third-person meshes spawn. Its
// read-back logs show the appearance never sticks on the received double.
// Repeat the same transaction call from redscript on the real double, then
// check the item visual itself. Suffixes such as '&FPP&Short' must keep their
// order: the third-person name replaces '&FPP' in place with '&TPP'.
@addMethod(GameObject)
private final func NightCoopPhotoHasAppearance(name: CName) -> Bool {
    return NotEquals(NameToString(name), "") && !Equals(name, n"None");
}

@addMethod(GameObject)
private final func NightCoopPhotoTppAppearanceName(base: CName) -> CName {
    if !this.NightCoopPhotoHasAppearance(base) { return base; }
    let text = NameToString(base);
    if StrContains(text, "&FPP") { return StringToName(StrReplace(text, "&FPP", "&TPP")); }
    if StrContains(text, "&TPP") { return StringToName(text); }
    return StringToName(s"\(text)&TPP");
}

@addMethod(GameObject)
private final func NightCoopGetPhotoAppearanceState(slot: TweakDBID) -> ref<NightCoopPhotoAppearanceState> {
    for state in this.m_nightCoopPhotoAppearances {
        if Equals(state.slot, slot) { return state; }
    }
    let state = new NightCoopPhotoAppearanceState();
    state.slot = slot;
    ArrayPush(this.m_nightCoopPhotoAppearances, state);
    return state;
}

// No refresh here on purpose. The main slot loop refreshes right after this,
// so the headwear visual is spawned once already wearing its TPP appearance
// instead of spawning in FPP and being corrected a pass later.
@addMethod(GameObject)
private final func NightCoopPhotoPrimeHeadwearAppearance(slot: TweakDBID, transactions: ref<TransactionSystem>) {
    let data = transactions.GetItemInSlot(this, slot);
    if !IsDefined(data) { return; }
    let itemID = data.GetItemID();
    if !ItemID.IsValid(itemID) { return; }
    let state = this.NightCoopGetPhotoAppearanceState(slot);
    if !Equals(state.item, itemID) {
        state.item = itemID;
        state.target = n"None";
    }
    let current = transactions.GetItemAppearance(this, itemID);
    let target = current;
    if this.NightCoopPhotoHasAppearance(current) {
        target = this.NightCoopPhotoTppAppearanceName(current);
    } else if this.NightCoopPhotoHasAppearance(state.target) {
        target = state.target;
    }
    if !this.NightCoopPhotoHasAppearance(target) { return; }
    state.target = target;
    if Equals(current, target) { return; }
    transactions.ChangeItemAppearanceByName(this, itemID, target);
    ArrayRemove(this.m_nightCoopPhotoRefreshed, itemID);
}

@addMethod(GameObject)
private final func NightCoopPhotoSetTppAppearance(slot: TweakDBID, transactions: ref<TransactionSystem>, opt preferred: CName) -> String {
    let data = transactions.GetItemInSlot(this, slot);
    if !IsDefined(data) { return "missing"; }
    let itemID = data.GetItemID();
    if !ItemID.IsValid(itemID) { return "invalid"; }
    let state = this.NightCoopGetPhotoAppearanceState(slot);
    if !Equals(state.item, itemID) {
        state.item = itemID;
        state.target = n"None";
    }
    let current = transactions.GetItemAppearance(this, itemID);
    let target = current;
    if this.NightCoopPhotoHasAppearance(preferred) {
        target = this.NightCoopPhotoTppAppearanceName(preferred);
    } else if this.NightCoopPhotoHasAppearance(current) {
        target = this.NightCoopPhotoTppAppearanceName(current);
    } else if this.NightCoopPhotoHasAppearance(state.target) {
        // The game can read the appearance back as None after a successful
        // change. Keep the desired name so the next pass can re-apply it.
        target = state.target;
    }
    if this.NightCoopPhotoHasAppearance(target) { state.target = target; }
    if !this.NightCoopPhotoHasAppearance(current) && this.NightCoopPhotoHasAppearance(state.target)
        && ArrayContains(this.m_nightCoopPhotoRefreshed, itemID) {
        // Already set and refreshed on an earlier retry; the read-back stays
        // None on some items. Do not churn the attachment every 100 ms.
        return s"ok unreadable spawned \(data.IsVisualSpawnAttached())";
    }
    let readBack = current;
    if !Equals(current, target) {
        // Never take the item out to force an appearance. Doing that removed
        // head and face items and made the double rebuild itself every pass.
        transactions.ChangeItemAppearanceByName(this, itemID, target);
        readBack = transactions.GetItemAppearance(this, itemID);
        transactions.RefreshAttachment(this, slot);
        if !ArrayContains(this.m_nightCoopPhotoRefreshed, itemID) {
            ArrayPush(this.m_nightCoopPhotoRefreshed, itemID);
        }
    } else if !ArrayContains(this.m_nightCoopPhotoRefreshed, itemID) {
        transactions.RefreshAttachment(this, slot);
        ArrayPush(this.m_nightCoopPhotoRefreshed, itemID);
    }
    let spawned = data.IsVisualSpawnAttached();
    if Equals(readBack, target) { return s"ok \(NameToString(readBack)) spawned \(spawned)"; }
    if !this.NightCoopPhotoHasAppearance(readBack) { return s"ok unreadable spawned \(spawned)"; }
    return s"wrong \(NameToString(current)) back \(NameToString(readBack)) spawned \(spawned)";
}

@addMethod(GameObject)
private final func NightCoopPhotoCacheSourceHead(source: ref<GameObject>, transactions: ref<TransactionSystem>) -> Bool {
    if !IsDefined(source) { return false; }
    let sourceHead = transactions.GetItemInSlot(source, t"AttachmentSlots.TppHead");
    if !IsDefined(sourceHead) { return false; }
    let sourceHeadID = sourceHead.GetItemID();
    if !ItemID.IsValid(sourceHeadID) { return false; }
    let sourceRecord = ItemID.GetTDBID(sourceHeadID);
    if !TDBID.IsValid(sourceRecord) { return false; }
    this.m_nightCoopPhotoSourceHeadRecord = sourceRecord;
    this.m_nightCoopPhotoSourceHeadAppearance = transactions.GetItemAppearance(source, sourceHeadID);
    return true;
}

@addMethod(GameObject)
private final func NightCoopPhotoEnsureHead(transactions: ref<TransactionSystem>) -> String {
    let slot = t"AttachmentSlots.TppHead";
    let current = transactions.GetItemInSlot(this, slot);
    if !IsDefined(current) && TDBID.IsValid(this.m_nightCoopPhotoSourceHeadRecord) {
        let request = ItemID.FromTDBID(this.m_nightCoopPhotoSourceHeadRecord);
        let preview = transactions.CreatePreviewItemID(request);
        if transactions.GivePreviewItemByItemID(this, request) {
            transactions.AddItemToSlot(this, slot, preview, true);
            transactions.RefreshAttachment(this, slot);
            current = transactions.GetItemInSlot(this, slot);
        }
    }
    if !IsDefined(current) { return "missing"; }
    return this.NightCoopPhotoSetTppAppearance(slot, transactions, this.m_nightCoopPhotoSourceHeadAppearance);
}

@addMethod(GameObject)
private final func NightCoopPhotoIsHeadSlot(slot: TweakDBID) -> Bool {
    return Equals(slot, t"OutfitSlots.Head")
        || Equals(slot, t"OutfitSlots.Mask")
        || Equals(slot, t"OutfitSlots.Balaclava")
        || Equals(slot, t"OutfitSlots.Glasses")
        || Equals(slot, t"OutfitSlots.Wreath")
        || Equals(slot, t"OutfitSlots.Eyes");
}

@addMethod(GameObject)
private final func NightCoopPhotoApplyHeadgearAppearances(allowed: array<TweakDBID>, transactions: ref<TransactionSystem>, verbose: Bool) -> String {
    let report = "";
    for slot in allowed {
        if this.NightCoopPhotoIsHeadSlot(slot) && IsDefined(transactions.GetItemInSlot(this, slot)) {
            let state = this.NightCoopPhotoSetTppAppearance(slot, transactions);
            if verbose { report += s" [\(TDBID.ToStringDEBUG(slot)) \(state)]"; }
        }
    }
    return report;
}

@addMethod(GameObject)
public final func NightCoopPhotoRefreshHeadwear() {
    if !this.NightCoopIsReceivedPhoto() { return; }
    let outfit = OutfitSystem.GetInstance(this.GetGame());
    if !IsDefined(outfit) { return; }
    let allowed = outfit.GetOutfitSlots();
    let transactions = GameInstance.GetTransactionSystem(this.GetGame());
    for slot in allowed {
        if this.NightCoopPhotoIsHeadSlot(slot) {
            this.NightCoopPhotoSetTppAppearance(slot, transactions);
        }
    }
}

// A received photo map owns the head and face slots. NightCoop's native body
// look can re-add the partner's normal mask, wreath or glasses after the bridge
// placed the pose outfit. Clear any head/face item that the current map does
// not declare for that slot, on every pass.
@addMethod(GameObject)
private final func NightCoopPhotoClearUndeclaredHeadwear(allowed: array<TweakDBID>, declaredSlots: array<TweakDBID>, declaredRecords: array<TweakDBID>, transactions: ref<TransactionSystem>) -> Int32 {
    let removed = 0;
    for slot in allowed {
        if this.NightCoopPhotoIsHeadSlot(slot) {
            let current = transactions.GetItemInSlot(this, slot);
            if IsDefined(current) {
                let record = ItemID.GetTDBID(current.GetItemID());
                let index = ArrayFindFirst(declaredSlots, slot);
                let keep = index >= 0 && Equals(declaredRecords[index], record);
                if !keep && index >= 0 {
                    if Equals(this.NightCoopPhotoProxyRecord(declaredRecords[index]), record) { keep = true; }
                }
                if !keep {
                    transactions.RemoveItemFromSlot(this, slot);
                    ArrayRemove(this.m_nightCoopPhotoRefreshed, current.GetItemID());
                    removed += 1;
                }
            }
        }
    }
    return removed;
}

// v5.7: a new pose-menu outfit replaces the previous one. NightCoop keeps the
// old EEX items attached, so the new records land on occupied slots. Remove
// exactly the identities this bridge placed last time before placing the new
// map; never touch slots or items outside the managed EEX set.
@addMethod(GameObject)
private final func NightCoopPhotoRemovePreviousOutfit(slots: array<TweakDBID>, records: array<TweakDBID>, transactions: ref<TransactionSystem>) -> Int32 {
    let removed = 0;
    let i = 0;
    while i < ArraySize(this.m_nightCoopPhotoPreviousSlots) {
        let slot = this.m_nightCoopPhotoPreviousSlots[i];
        let record = this.m_nightCoopPhotoPreviousRecords[i];
        let keep = false;
        let j = 0;
        while j < ArraySize(slots) {
            if Equals(slots[j], slot) && Equals(records[j], record) {
                keep = true;
                break;
            }
            j += 1;
        }
        if !keep {
            let current = transactions.GetItemInSlot(this, slot);
            if IsDefined(current) && Equals(ItemID.GetTDBID(current.GetItemID()), record) {
                transactions.RemoveItemFromSlot(this, slot);
                ArrayRemove(this.m_nightCoopPhotoRefreshed, current.GetItemID());
                removed += 1;
            }
        }
        i += 1;
    }
    ArrayClear(this.m_nightCoopPhotoPreviousSlots);
    ArrayClear(this.m_nightCoopPhotoPreviousRecords);
    return removed;
}

// Run only on the first apply after a debounced slot map. Removes every
// managed EEX item the settled map does not declare, including body pieces the
// previous outfit left behind or NightCoop re-added.
@addMethod(GameObject)
private final func NightCoopPhotoClearUndeclared(allowed: array<TweakDBID>, declaredRecords: array<TweakDBID>, transactions: ref<TransactionSystem>) -> Int32 {
    let removed = 0;
    for slot in allowed {
        let current = transactions.GetItemInSlot(this, slot);
        if IsDefined(current) {
            let record = ItemID.GetTDBID(current.GetItemID());
            let keep = ArrayContains(declaredRecords, record);
            if !keep {
                for original in declaredRecords {
                    if Equals(this.NightCoopPhotoProxyRecord(original), record) {
                        keep = true;
                        break;
                    }
                }
            }
            if !keep {
                transactions.RemoveItemFromSlot(this, slot);
                ArrayRemove(this.m_nightCoopPhotoRefreshed, current.GetItemID());
                removed += 1;
            }
        }
    }
    return removed;
}

@addField(GameObject)
private let m_nightCoopPhotoVerbose: Bool;

@addMethod(GameObject)
public final func NightCoopPhotoSetVerbose(verbose: Bool) {
    this.m_nightCoopPhotoVerbose = verbose;
}

@addMethod(GameObject)
public final func NightCoopPhotoApplySlots(snapshot: array<TweakDBID>, opt source: ref<GameObject>) -> String {
    return this.NightCoopPhotoApplySlotsInternal(snapshot, source, false);
}

@addMethod(GameObject)
public final func NightCoopPhotoApplySlotsSettled(snapshot: array<TweakDBID>, opt source: ref<GameObject>) -> String {
    return this.NightCoopPhotoApplySlotsInternal(snapshot, source, true);
}

@addMethod(GameObject)
private final func NightCoopPhotoApplySlotsInternal(snapshot: array<TweakDBID>, opt source: ref<GameObject>, settled: Bool) -> String {
    let verbose = this.m_nightCoopPhotoVerbose;
    if !this.NightCoopIsReceivedPhoto() { return "excluded: not a received photo actor"; }
    if ArraySize(snapshot) > 108 || ArraySize(snapshot) % 2 != 0 { return "rejected: snapshot size"; }
    let outfit = OutfitSystem.GetInstance(this.GetGame());
    if !IsDefined(outfit) { return "waiting: Equipment-EX"; }
    let allowed = outfit.GetOutfitSlots();
    let slots: array<TweakDBID>;
    let records: array<TweakDBID>;
    let ids: array<ItemID>;
    let inventory: array<wref<gameItemData>>;
    let transactions = GameInstance.GetTransactionSystem(this.GetGame());
    if !transactions.GetItemList(this, inventory) { return "waiting: photo inventory"; }
    this.NightCoopPhotoCacheSourceHead(source, transactions);
    let sourceSlots = "";
    if verbose && IsDefined(source) {
        let sourcePuppet = source as ScriptedPuppet;
        if IsDefined(sourcePuppet) {
            let sourceRecord = sourcePuppet.GetRecord();
            if IsDefined(sourceRecord) {
                let slots = TweakDBInterface.GetForeignKeyArray(sourceRecord.GetRecordID() + t".attachmentSlots");
                let hasMask = ArrayContains(slots, t"OutfitSlots.Mask");
                let hasWreath = ArrayContains(slots, t"OutfitSlots.Wreath");
                sourceSlots = s"partner slots \(ArraySize(slots)); mask \(hasMask); wreath \(hasWreath)";
            }
        }
    }
    let i = 0;
    let declaredSlots: array<TweakDBID>;
    let declaredRecords: array<TweakDBID>;
    let ignored = 0;
    let deferred = 0;
    let unavailableDetails = "";
    // v5.5: plan the whole packet before mutations. Unknown/missing entries
    // must not suppress unrelated valid headgear. Keep local slot/clothing
    // checks and full received ItemIDs; never grant arbitrary source records.
    while i < ArraySize(snapshot) {
        let slot = snapshot[i];
        let record = snapshot[i + 1];
        if ArrayContains(declaredSlots, slot) || ArrayContains(declaredRecords, record) {
            return "rejected: duplicate source slot or record";
        }
        ArrayPush(declaredSlots, slot);
        ArrayPush(declaredRecords, record);
        if !ArrayContains(allowed, slot) || !IsDefined(TweakDBInterface.GetClothingRecord(record)) {
            ignored += 1;
            if verbose { unavailableDetails += s" [unavailable slot/item: \(TDBID.ToStringDEBUG(slot)) -> \(TDBID.ToStringDEBUG(record))]"; }
        } else {
            let receivedID = ItemID.None();
            for data in inventory {
                if IsDefined(data) && Equals(ItemID.GetTDBID(data.GetID()), record) {
                    receivedID = data.GetID();
                    break;
                }
            }
            if ItemID.IsValid(receivedID) {
                ArrayPush(slots, slot);
                ArrayPush(records, record);
                ArrayPush(ids, receivedID);
            } else {
                let request = ItemID.FromTDBID(record);
                let preview = transactions.CreatePreviewItemID(request);
                if transactions.GivePreviewItemByItemID(this, request) {
                    receivedID = preview;
                }
                if ItemID.IsValid(receivedID) {
                    ArrayPush(slots, slot);
                    ArrayPush(records, record);
                    ArrayPush(ids, receivedID);
                } else {
                    deferred += 1;
                    if verbose { unavailableDetails += s" [waiting for received inventory: \(TDBID.ToStringDEBUG(record))]"; }
                }
            }
        }
        i += 2;
    }
    if ArraySize(snapshot) > 0 && ArraySize(slots) == 0 {
        if verbose { return s"waiting: no ready local clothing entries; unavailable \(ignored); deferred \(deferred)\(unavailableDetails)"; }
        return "";
    }

    let sourceRecords: array<TweakDBID>;
    for record in records { ArrayPush(sourceRecords, record); }
    let proxies: array<ref<NightCoopPhotoProxyState>>;
    let details = "";
    // A proxy belongs only to this received photo actor. Retain source presence
    // checks even when its received inventory is temporarily not ready.
    for state in this.m_nightCoopPhotoProxies {
        if !ArrayContains(declaredRecords, state.original) {
            for slot in allowed {
                let stale = transactions.GetItemInSlot(this, slot);
                if IsDefined(stale) && Equals(ItemID.GetTDBID(stale.GetItemID()), state.record) {
                    transactions.RemoveItemFromSlot(this, slot);
                    ArrayRemove(this.m_nightCoopPhotoRefreshed, stale.GetItemID());
                }
            }
            state.submitted = false;
            state.attached = false;
        }
    }
    i = 0;
    while i < ArraySize(records) {
        let proxy = this.NightCoopPhotoProxyRecord(records[i]);
        let ready: ref<NightCoopPhotoProxyState>;
        if TDBID.IsValid(proxy) && IsDefined(TweakDBInterface.GetClothingRecord(proxy)) {
            let state = this.NightCoopGetPhotoProxyState(records[i], proxy);
            if !state.tried {
                state.tried = true;
                let request = ItemID.FromTDBID(proxy);
                state.item = transactions.CreatePreviewItemID(request);
                state.given = transactions.GivePreviewItemByItemID(this, request);
            }
            let previewData = transactions.GetItemData(this, state.item);
            if state.given && IsDefined(previewData)
                && Equals(previewData.GetID(), state.item)
                && Equals(ItemID.GetTDBID(previewData.GetID()), proxy) {
                records[i] = proxy;
                ids[i] = previewData.GetID();
                ready = state;
            } else {
                if verbose { details += s" [proxy not ready: \(TDBID.ToStringDEBUG(sourceRecords[i]))]"; }
            }
        }
        ArrayPush(proxies, ready);
        i += 1;
    }
    let oldRemoved = this.NightCoopPhotoRemovePreviousOutfit(slots, records, transactions);
    let headwearRemoved = this.NightCoopPhotoClearUndeclaredHeadwear(allowed, declaredSlots, declaredRecords, transactions);
    let staleRemoved = 0;
    if settled {
        staleRemoved = this.NightCoopPhotoClearUndeclared(allowed, declaredRecords, transactions);
    }
    let removed = 0;
    let moved = 0;
    let correct = 0;
    let visuals = 0;
    let failed = 0;
    let conflicts = 0;
    let refreshed = 0;
    let rolledBack = 0;
    let oldSlots: array<TweakDBID>;
    let oldIDs: array<ItemID>;
    let oldIndexes: array<Int32>;
    // Vacate only mapped items. Save concrete identities so unsuccessful moves
    // can return to their previous slot instead of erasing a working visual.
    for slot in allowed {
        let current = transactions.GetItemInSlot(this, slot);
        if IsDefined(current) {
            let record = ItemID.GetTDBID(current.GetItemID());
            let index = ArrayFindFirst(records, record);
            if index < 0 { index = ArrayFindFirst(sourceRecords, record); }
            if index >= 0 && NotEquals(slot, slots[index]) {
                ArrayPush(oldSlots, slot);
                ArrayPush(oldIDs, current.GetItemID());
                ArrayPush(oldIndexes, index);
                transactions.RemoveItemFromSlot(this, slot);
                ArrayRemove(this.m_nightCoopPhotoRefreshed, current.GetItemID());
                removed += 1;
            }
        }
    }
    i = 0;
    while i < ArraySize(slots) {
        let state = proxies[i];
        let current = transactions.GetItemInSlot(this, slots[i]);
        if IsDefined(current) && Equals(ItemID.GetTDBID(current.GetItemID()), records[i]) {
            correct += 1;
        } else {
            if IsDefined(current) && !(IsDefined(state)
                && Equals(ItemID.GetTDBID(current.GetItemID()), state.original)) {
                conflicts += 1;
                if verbose { details += s" [occupied: \(TDBID.ToStringDEBUG(slots[i])) -> \(TDBID.ToStringDEBUG(sourceRecords[i]))]"; }
            } else {
                if IsDefined(state) && state.submitted {
                    if verbose { details += s" [proxy pending: \(TDBID.ToStringDEBUG(sourceRecords[i]))]"; }
                } else {
                    if transactions.AddItemToSlot(this, slots[i], ids[i], true) {
                        moved += 1;
                        if IsDefined(state) { state.submitted = true; }
                    } else {
                        failed += 1;
                        if verbose {
                            let recordSlots = TweakDBInterface.GetForeignKeyArray((this as ScriptedPuppet).GetRecord().GetRecordID() + t".attachmentSlots");
                            let placements = TweakDBInterface.GetForeignKeyArray(records[i] + t".placementSlots");
                            details += s" [attach rejected: \(TDBID.ToStringDEBUG(sourceRecords[i])) -> \(TDBID.ToStringDEBUG(slots[i])); slot registered=\(ArrayContains(recordSlots, slots[i])); placement allowed=\(ArrayContains(placements, slots[i]))]";
                        }
                    }
                }
            }
        }
        current = transactions.GetItemInSlot(this, slots[i]);
        if IsDefined(current) && Equals(ItemID.GetTDBID(current.GetItemID()), records[i])
            && this.NightCoopPhotoIsHeadSlot(slots[i]) {
            this.NightCoopPhotoPrimeHeadwearAppearance(slots[i], transactions);
        }
        if IsDefined(current) && Equals(ItemID.GetTDBID(current.GetItemID()), records[i])
            && !ArrayContains(this.m_nightCoopPhotoRefreshed, current.GetItemID()) {
            transactions.RefreshAttachment(this, slots[i]);
            ArrayPush(this.m_nightCoopPhotoRefreshed, current.GetItemID());
            refreshed += 1;
        }
        current = transactions.GetItemInSlot(this, slots[i]);
        if IsDefined(current) && Equals(ItemID.GetTDBID(current.GetItemID()), records[i]) {
            if current.IsVisualSpawnAttached() {
                visuals += 1;
            } else if verbose {
                details += s" [visual missing: \(TDBID.ToStringDEBUG(slots[i])) -> \(TDBID.ToStringDEBUG(sourceRecords[i]))]";
            }
        }
        if IsDefined(state) {
            if IsDefined(current) && Equals(ItemID.GetTDBID(current.GetItemID()), state.record)
                && current.IsVisualSpawnAttached() {
                state.attached = true;
                if verbose { details += s" [photo proxy attached: \(TDBID.ToStringDEBUG(state.original))]"; }
                for slot in allowed {
                    if NotEquals(slot, slots[i]) {
                        let originalItem = transactions.GetItemInSlot(this, slot);
                        if IsDefined(originalItem) && Equals(ItemID.GetTDBID(originalItem.GetItemID()), state.original) {
                            transactions.RemoveItemFromSlot(this, slot);
                            ArrayRemove(this.m_nightCoopPhotoRefreshed, originalItem.GetItemID());
                        }
                    }
                }
            } else {
                if state.attached {
                    state.attached = false;
                    state.submitted = false;
                    ArrayRemove(this.m_nightCoopPhotoRefreshed, state.item);
                }
            }
        }
        i += 1;
    }
    i = 0;
    while i < ArraySize(oldSlots) {
        let targetItem = transactions.GetItemInSlot(this, slots[oldIndexes[i]]);
        let completed = IsDefined(targetItem)
            && Equals(ItemID.GetTDBID(targetItem.GetItemID()), records[oldIndexes[i]])
            && targetItem.IsVisualSpawnAttached();
        if !completed && !IsDefined(transactions.GetItemInSlot(this, oldSlots[i])) {
            if transactions.AddItemToSlot(this, oldSlots[i], oldIDs[i], true) {
                rolledBack += 1;
            } else if verbose {
                details += s" [rollback rejected: \(TDBID.ToStringDEBUG(oldSlots[i]))]";
            }
        }
        i += 1;
    }
    let headState = this.NightCoopPhotoEnsureHead(transactions);
    let headgearState = this.NightCoopPhotoApplyHeadgearAppearances(allowed, transactions, verbose);
    ArrayClear(this.m_nightCoopPhotoPreviousSlots);
    ArrayClear(this.m_nightCoopPhotoPreviousRecords);
    i = 0;
    while i < ArraySize(slots) {
        // Track what is really in the managed slots, not only the intended
        // records, so a later outfit change can clear a refused placement.
        let placed = transactions.GetItemInSlot(this, slots[i]);
        if IsDefined(placed) {
            ArrayPush(this.m_nightCoopPhotoPreviousSlots, slots[i]);
            ArrayPush(this.m_nightCoopPhotoPreviousRecords, ItemID.GetTDBID(placed.GetItemID()));
        }
        i += 1;
    }
    let declaredDetails = "";
    if verbose {
        i = 0;
        while i < ArraySize(declaredSlots) {
            declaredDetails += s" \(TDBID.ToStringDEBUG(declaredSlots[i]))=\(TDBID.ToStringDEBUG(declaredRecords[i]))";
            i += 1;
        }
    }
    if settled {
        // One frame later the new headwear items are readable; set their TPP
        // appearance and refresh before the next two-second pass.
        GameInstance.GetDelaySystem(this.GetGame()).DelayCallback(NightCoopPhotoHeadwearRefresh.Create(this), 1.0 / 60.0, false);
    }
    let meshes = this.NightCoopPhotoRepairMeshes();
    if !verbose { return ""; }
    return s"SDK exact slots \(ArraySize(slots)); correct \(correct); visuals \(visuals); head \(headState); headgear\(headgearState); \(sourceSlots); meshes \(meshes); moved \(moved); removed \(removed); old removed \(oldRemoved); headwear removed \(headwearRemoved); stale removed \(staleRemoved); settled \(settled); refresh \(refreshed); conflicts \(conflicts); failed \(failed); rollback \(rolledBack); unavailable \(ignored); deferred \(deferred); declared\(declaredDetails)\(details)\(unavailableDetails)";
}

public class NightCoopPhotoProxyState extends IScriptable {
    public let original: TweakDBID;
    public let record: TweakDBID;
    public let item: ItemID;
    public let tried: Bool;
    public let given: Bool;
    public let submitted: Bool;
    public let attached: Bool;
}

@addField(GameObject)
private let m_nightCoopPhotoProxies: array<ref<NightCoopPhotoProxyState>>;

@addMethod(GameObject)
private final func NightCoopGetPhotoProxyState(original: TweakDBID, record: TweakDBID) -> ref<NightCoopPhotoProxyState> {
    for state in this.m_nightCoopPhotoProxies {
        if Equals(state.original, original) { return state; }
    }
    let state = new NightCoopPhotoProxyState();
    state.original = original;
    state.record = record;
    ArrayPush(this.m_nightCoopPhotoProxies, state);
    return state;
}

@addMethod(GameObject)
private final func NightCoopPhotoProxyRecord(original: TweakDBID) -> TweakDBID {
    if !this.NightCoopIsReceivedPhoto() { return TDBID.None(); }
    let female = Equals(this.GetTemplatePath(), r"base\\characters\\entities\\player\\photo_mode\\player_wa_photomode.ent");
    if Equals(original, t"Items.raid_psy_visor4_accessories_silver") { return female ? t"Items.NCoopPhotoSpiderSilverFemale" : t"Items.NCoopPhotoSpiderSilverMale"; }
    if Equals(original, t"Items.raid_psy_visor4_accessories_black") { return female ? t"Items.NCoopPhotoSpiderBlackFemale" : t"Items.NCoopPhotoSpiderBlackMale"; }
    if Equals(original, t"Items.raid_psy_visor2_tubes_rusty") { return female ? t"Items.NCoopPhotoRustyTubesFemale" : t"Items.NCoopPhotoRustyTubesMale"; }
    if Equals(original, t"Items.ew_carol_head") { return female ? t"Items.NCoopPhotoCarolFemale" : TDBID.None(); }
    if Equals(original, t"Items.xrxcombheadgr_c") { return female ? t"Items.NCoopPhotoXrxHeadCFemale" : t"Items.NCoopPhotoXrxHeadCMale"; }
    return TDBID.None();
}

// Separate TPP-only records; original wearable/FPP records are untouched.
// All configured EX destinations are allowed on the clone, because a peer's
// per-save Equipment-EX mapping need not equal this machine's item mapping.
public class NightCoopPhotoHeadgearRecords extends ScriptableTweak {
    protected func OnApply() -> Void {
        let batch = TweakDBManager.StartBatch();
        let suffixes: array<TweakDBID>;
        let placements: array<TweakDBID>;
        for slot in OutfitConfig.OutfitSlots() { ArrayPush(placements, slot.slotID); }
        if IsDefined(TweakDBInterface.GetClothingRecord(t"Items.raid_psy_visor4_accessories_silver")) {
            batch.CloneRecord(n"Items.NCoopPhotoSpiderSilverFemale", t"Items.raid_psy_visor4_accessories_silver");
            batch.SetFlat(t"Items.NCoopPhotoSpiderSilverFemale.appearanceName", n"raid_psy_visor4_accessories_silver_&Female&TPP");
            batch.SetFlat(t"Items.NCoopPhotoSpiderSilverFemale.appearanceSuffixes", suffixes);
            batch.SetFlat(t"Items.NCoopPhotoSpiderSilverFemale.placementSlots", placements);
            batch.UpdateRecord(t"Items.NCoopPhotoSpiderSilverFemale");
            batch.CloneRecord(n"Items.NCoopPhotoSpiderSilverMale", t"Items.raid_psy_visor4_accessories_silver");
            batch.SetFlat(t"Items.NCoopPhotoSpiderSilverMale.appearanceName", n"raid_psy_visor4_accessories_silver_&Male&TPP");
            batch.SetFlat(t"Items.NCoopPhotoSpiderSilverMale.appearanceSuffixes", suffixes);
            batch.SetFlat(t"Items.NCoopPhotoSpiderSilverMale.placementSlots", placements);
            batch.UpdateRecord(t"Items.NCoopPhotoSpiderSilverMale");
        }
        if IsDefined(TweakDBInterface.GetClothingRecord(t"Items.raid_psy_visor4_accessories_black")) {
            batch.CloneRecord(n"Items.NCoopPhotoSpiderBlackFemale", t"Items.raid_psy_visor4_accessories_black");
            batch.SetFlat(t"Items.NCoopPhotoSpiderBlackFemale.appearanceName", n"raid_psy_visor4_accessories_black_&Female&TPP");
            batch.SetFlat(t"Items.NCoopPhotoSpiderBlackFemale.appearanceSuffixes", suffixes);
            batch.SetFlat(t"Items.NCoopPhotoSpiderBlackFemale.placementSlots", placements);
            batch.UpdateRecord(t"Items.NCoopPhotoSpiderBlackFemale");
            batch.CloneRecord(n"Items.NCoopPhotoSpiderBlackMale", t"Items.raid_psy_visor4_accessories_black");
            batch.SetFlat(t"Items.NCoopPhotoSpiderBlackMale.appearanceName", n"raid_psy_visor4_accessories_black_&Male&TPP");
            batch.SetFlat(t"Items.NCoopPhotoSpiderBlackMale.appearanceSuffixes", suffixes);
            batch.SetFlat(t"Items.NCoopPhotoSpiderBlackMale.placementSlots", placements);
            batch.UpdateRecord(t"Items.NCoopPhotoSpiderBlackMale");
        }
        if IsDefined(TweakDBInterface.GetClothingRecord(t"Items.raid_psy_visor2_tubes_rusty")) {
            batch.CloneRecord(n"Items.NCoopPhotoRustyTubesFemale", t"Items.raid_psy_visor2_tubes_rusty");
            batch.SetFlat(t"Items.NCoopPhotoRustyTubesFemale.appearanceName", n"raid_psy_visor2_tubes_rusty_&Female&TPP");
            batch.SetFlat(t"Items.NCoopPhotoRustyTubesFemale.appearanceSuffixes", suffixes);
            batch.SetFlat(t"Items.NCoopPhotoRustyTubesFemale.placementSlots", placements);
            batch.UpdateRecord(t"Items.NCoopPhotoRustyTubesFemale");
            batch.CloneRecord(n"Items.NCoopPhotoRustyTubesMale", t"Items.raid_psy_visor2_tubes_rusty");
            batch.SetFlat(t"Items.NCoopPhotoRustyTubesMale.appearanceName", n"raid_psy_visor2_tubes_rusty_&Male&TPP");
            batch.SetFlat(t"Items.NCoopPhotoRustyTubesMale.appearanceSuffixes", suffixes);
            batch.SetFlat(t"Items.NCoopPhotoRustyTubesMale.placementSlots", placements);
            batch.UpdateRecord(t"Items.NCoopPhotoRustyTubesMale");
        }
        if IsDefined(TweakDBInterface.GetClothingRecord(t"Items.ew_carol_head")) {
            batch.CloneRecord(n"Items.NCoopPhotoCarolFemale", t"Items.ew_carol_head");
            batch.SetFlat(t"Items.NCoopPhotoCarolFemale.appearanceName", n"ew_carol_head_&Female&TPP");
            batch.SetFlat(t"Items.NCoopPhotoCarolFemale.appearanceSuffixes", suffixes);
            batch.SetFlat(t"Items.NCoopPhotoCarolFemale.placementSlots", placements);
            batch.UpdateRecord(t"Items.NCoopPhotoCarolFemale");
        }
        if IsDefined(TweakDBInterface.GetClothingRecord(t"Items.xrxcombheadgr_c")) {
            batch.CloneRecord(n"Items.NCoopPhotoXrxHeadCFemale", t"Items.xrxcombheadgr_c");
            batch.SetFlat(t"Items.NCoopPhotoXrxHeadCFemale.appearanceName", n"xrxcombheadgr_c_&Female&TPP");
            batch.SetFlat(t"Items.NCoopPhotoXrxHeadCFemale.appearanceSuffixes", suffixes);
            batch.SetFlat(t"Items.NCoopPhotoXrxHeadCFemale.placementSlots", placements);
            batch.UpdateRecord(t"Items.NCoopPhotoXrxHeadCFemale");
            batch.CloneRecord(n"Items.NCoopPhotoXrxHeadCMale", t"Items.xrxcombheadgr_c");
            batch.SetFlat(t"Items.NCoopPhotoXrxHeadCMale.appearanceName", n"xrxcombheadgr_c_&Male&TPP");
            batch.SetFlat(t"Items.NCoopPhotoXrxHeadCMale.appearanceSuffixes", suffixes);
            batch.SetFlat(t"Items.NCoopPhotoXrxHeadCMale.placementSlots", placements);
            batch.UpdateRecord(t"Items.NCoopPhotoXrxHeadCMale");
        }
        batch.Commit();
    }
}
