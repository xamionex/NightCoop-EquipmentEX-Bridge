module EquipmentEx

// NightCoop clones these records at runtime. Ensure its clones inherit EVERY
// installed extra slot even when E-EX's display-name/template heuristic skips them.
public class NightCoopPhotoExtraSlotRegistration extends ScriptableTweak {
    protected func OnApply() -> Void {
        let batch = TweakDBManager.StartBatch();
        for recordID in [t"Character.TPP_Player_Cutscene_Female", t"Character.TPP_Player_Cutscene_Male"] {
            let slots = TweakDBInterface.GetForeignKeyArray(recordID + t".attachmentSlots");
            for extra in OutfitConfig.OutfitSlots() {
                if !ArrayContains(slots, extra.slotID) { ArrayPush(slots, extra.slotID); }
            }
            batch.SetFlat(recordID + t".attachmentSlots", slots);
            batch.UpdateRecord(recordID);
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

@addMethod(GameObject)
public final func NightCoopIsReceivedPhoto() -> Bool {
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

@addMethod(GameObject)
public final func NightCoopPhotoApplySlots(snapshot: array<TweakDBID>) -> String {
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
            unavailableDetails += s" [unavailable slot/item: \(TDBID.ToStringDEBUG(slot)) -> \(TDBID.ToStringDEBUG(record))]";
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
                deferred += 1;
                unavailableDetails += s" [waiting for received inventory: \(TDBID.ToStringDEBUG(record))]";
            }
        }
        i += 2;
    }
    if ArraySize(snapshot) > 0 && ArraySize(slots) == 0 {
        return s"waiting: no ready local clothing entries; unavailable \(ignored); deferred \(deferred)\(unavailableDetails)";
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
                details += s" [proxy not ready: \(TDBID.ToStringDEBUG(sourceRecords[i]))]";
            }
        }
        ArrayPush(proxies, ready);
        i += 1;
    }
    let removed = 0;
    let moved = 0;
    let correct = 0;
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
                details += s" [occupied: \(TDBID.ToStringDEBUG(slots[i])) -> \(TDBID.ToStringDEBUG(sourceRecords[i]))]";
            } else {
                if IsDefined(state) && state.submitted {
                    details += s" [proxy pending: \(TDBID.ToStringDEBUG(sourceRecords[i]))]";
                } else {
                    if transactions.AddItemToSlot(this, slots[i], ids[i], true) {
                        moved += 1;
                        if IsDefined(state) { state.submitted = true; }
                    } else {
                        failed += 1;
                        let recordSlots = TweakDBInterface.GetForeignKeyArray((this as ScriptedPuppet).GetRecord().GetRecordID() + t".attachmentSlots");
                        let placements = TweakDBInterface.GetForeignKeyArray(records[i] + t".placementSlots");
                        details += s" [attach rejected: \(TDBID.ToStringDEBUG(sourceRecords[i])) -> \(TDBID.ToStringDEBUG(slots[i])); slot registered=\(ArrayContains(recordSlots, slots[i])); placement allowed=\(ArrayContains(placements, slots[i]))]";
                    }
                }
            }
        }
        current = transactions.GetItemInSlot(this, slots[i]);
        if IsDefined(current) && Equals(ItemID.GetTDBID(current.GetItemID()), records[i])
            && !ArrayContains(this.m_nightCoopPhotoRefreshed, current.GetItemID()) {
            transactions.RefreshAttachment(this, slots[i]);
            ArrayPush(this.m_nightCoopPhotoRefreshed, current.GetItemID());
            refreshed += 1;
        }
        if IsDefined(state) {
            if IsDefined(current) && Equals(ItemID.GetTDBID(current.GetItemID()), state.record)
                && current.IsVisualSpawnAttached() {
                state.attached = true;
                details += s" [photo proxy attached: \(TDBID.ToStringDEBUG(state.original))]";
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
            if transactions.AddItemToSlot(this, oldSlots[i], oldIDs[i], true) { rolledBack += 1; }
            else { details += s" [rollback rejected: \(TDBID.ToStringDEBUG(oldSlots[i]))]"; }
        }
        i += 1;
    }
    return s"SDK exact slots \(ArraySize(slots)); correct \(correct); moved \(moved); removed \(removed); refresh \(refreshed); conflicts \(conflicts); failed \(failed); rollback \(rolledBack); unavailable \(ignored); deferred \(deferred)\(details)\(unavailableDetails)";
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
