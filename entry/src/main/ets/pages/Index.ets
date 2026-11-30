import { bundleManager } from '@kit.AbilityKit';

@Entry
@Component
struct Index {
  @State activeDialog: string = '';
  @State versionLabel: string = '';
  @State canId: string = '65';
  @State canIdInput: string = '65';
  @State canIdError: string = '';
  @State lastFailureTime: string = '';
  countdownController: TextTimerController = new TextTimerController();

  private twoDigits(value: number): string {
    return value < 10 ? '0' + value.toString() : value.toString();
  }

  aboutToAppear(): void {
    const now = new Date();
    this.lastFailureTime = now.getFullYear().toString() + '-' +
      this.twoDigits(now.getMonth() + 1) + '-' + this.twoDigits(now.getDate()) + ' ' +
      this.twoDigits(now.getHours()) + ':' + this.twoDigits(now.getMinutes()) + ':' +
      this.twoDigits(now.getSeconds());
    bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION, (err, info) => {
      if (!err && info.versionName) {
        this.versionLabel = 'V' + info.versionName.replace(/^[vV]/, '');
      }
    });
  }
  @Builder
  testRow(title: Resource, item: string) {
    Row({ space: 8 }) {
      Text('⚙').fontSize(23).fontColor($r('app.color.text_primary'))
        .width(26).height(34).textAlign(TextAlign.Center)
        .onClick(() => { this.activeDialog = item; })
      Column({ space: 2 }) {
        Text(title).fontSize(17).fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Row({ space: 0 }) {
          Text($r('app.string.last_failure')).fontSize(12)
            .fontColor($r('app.color.failure'))
          Text(this.lastFailureTime).fontSize(12)
            .fontColor($r('app.color.failure'))
        }
      }
      .width(210).alignItems(HorizontalAlign.Start)
      Text($r('app.string.success_zero')).fontSize(14)
        .fontColor($r('app.color.success')).width(70)
      Text($r('app.string.fail_zero')).fontSize(14)
        .fontColor($r('app.color.failure')).width(70)
      Checkbox().select(true).selectedColor($r('app.color.accent'))
        .width(24).height(24)
    }
    .width('100%').height(56).padding({ left: 12, right: 10 })
    .backgroundColor($r('app.color.surface')).borderRadius(10)
    .borderWidth(2).borderColor($r('app.color.border'))
  }

  @Builder
  networkCard(title: Resource) {
    Column({ space: 5 }) {
      Text(title).fontSize(16).fontWeight(FontWeight.Bold)
      Text($r('app.string.success_zero')).fontSize(13)
      Text($r('app.string.fail_zero')).fontSize(13)
    }
    .width(145).height(82).padding({ left: 10, top: 7 })
    .alignItems(HorizontalAlign.Start)
    .backgroundColor($r('app.color.pink_fill')).borderRadius(10)
    .borderWidth(2).borderColor($r('app.color.pink_border'))
  }

  @Builder
  cameraTile(title: Resource) {
    Column({ space: 8 }) {
      Text(title).fontSize(15).fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.camera_text'))
      Text($r('app.string.camera_waiting')).fontSize(13)
        .fontColor($r('app.color.camera_muted'))
    }
    .width('49%').height(170).justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor($r('app.color.camera_background')).borderRadius(8)
  }

  @Builder
  optionChip(title: Resource) {
    Row({ space: 4 }) {
      Checkbox().select(false).selectedColor($r('app.color.accent'))
        .width(21).height(21)
      Text(title).fontSize(14).fontColor($r('app.color.text_primary'))
    }
    .height(38).padding({ left: 6, right: 8 })
    .backgroundColor($r('app.color.pink_soft')).borderRadius(10)
    .borderWidth(1).borderColor($r('app.color.pink_border'))
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column({ space: 8 }) {
      Row({ space: 12 }) {
        Column({ space: 5 }) {
          Row({ space: 10 }) {
            Row() {
              TextTimer({ isCountDown: true, count: 60000, controller: this.countdownController })
                .format('ss')
                .fontSize(18).fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
                .onAppear(() => {
                  this.countdownController.start();
                })
            }
            .width(50).height(32).justifyContent(FlexAlign.Center)
            .backgroundColor($r('app.color.pink_fill')).borderRadius(8)
            Text($r('app.string.cfat_title')).fontSize(32)
              .fontWeight(FontWeight.Bold).fontColor($r('app.color.accent'))
            Text(this.versionLabel).fontSize(14)
              .fontWeight(FontWeight.Medium).fontColor($r('app.color.text_secondary'))
            Text($r('app.string.open_harmony')).fontSize(14)
              .fontColor($r('app.color.text_secondary'))
            Text($r('app.string.ui_preview')).fontSize(14)
              .fontColor($r('app.color.text_secondary'))
          }
          .width('100%').height(46)
          this.testRow($r('app.string.test_network'), 'network')
          this.testRow($r('app.string.test_baseband'), 'baseband')
          this.testRow($r('app.string.test_bluetooth'), 'bluetooth')
          this.testRow($r('app.string.test_gps'), 'gps')
          this.testRow($r('app.string.test_cpcomm'), 'cpcomm')
          Text($r('app.string.network_targets')).fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_secondary')).margin({ top: 4 })
          Row({ space: 6 }) {
            this.networkCard($r('app.string.net_baidu'))
            this.networkCard($r('app.string.net_10086'))
            this.networkCard($r('app.string.net_google_dns'))
          }
          .width('100%')
        }
        .width(480).alignItems(HorizontalAlign.Start)

        Column({ space: 8 }) {
          Column({ space: 6 }) {
            Row({ space: 6 }) {
              this.cameraTile($r('app.string.camera_front'))
              this.cameraTile($r('app.string.camera_rear'))
            }
            .width('100%')
            Row({ space: 6 }) {
              this.cameraTile($r('app.string.camera_left'))
              this.cameraTile($r('app.string.camera_right'))
            }
            .width('100%')
          }
          .width('100%').padding(6)
          .backgroundColor($r('app.color.surface')).borderRadius(10)
          .borderWidth(2).borderColor($r('app.color.border'))

          Row({ space: 10 }) {
            Row({ space: 10 }) {
              Row({ space: 2 }) {
                Radio({ value: '1080p', group: 'resolution' })
                  .checked(true).width(20).height(20)
                Text($r('app.string.resolution_1080p')).fontSize(14)
              }
              Row({ space: 2 }) {
                Radio({ value: '720p', group: 'resolution' })
                  .checked(false).width(20).height(20)
                Text($r('app.string.resolution_720p')).fontSize(14)
              }
            }
            .height(34).padding({ left: 8, right: 8 })
            .backgroundColor($r('app.color.pink_soft')).borderRadius(8)
            Blank()
            Column({ space: 0 }) {
              Row({ space: 0 }) {
                Text($r('app.string.can_id')).fontSize(17)
                  .fontWeight(FontWeight.Bold).fontColor($r('app.color.accent'))
                Text(this.canId).fontSize(17)
                  .fontWeight(FontWeight.Bold).fontColor($r('app.color.accent'))
              }
              Image($r('app.media.can'))
                .width(112).height(44).objectFit(ImageFit.Cover)
                .onClick(() => {
                  this.canIdInput = this.canId;
                  this.canIdError = '';
                  this.activeDialog = 'can';
                })
            }
            .alignItems(HorizontalAlign.Center)
          }
          .width('100%').alignItems(VerticalAlign.Top)
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Start)
      }
      .width('100%').layoutWeight(1).alignItems(VerticalAlign.Top)

      Row({ space: 7 }) {
        this.optionChip($r('app.string.option_grab_log'))
        this.optionChip($r('app.string.option_restart'))
        this.optionChip($r('app.string.option_ignore_failure'))
        this.optionChip($r('app.string.option_alert_sound'))
        Blank()
        Column({ space: 2 }) {
          Text($r('app.string.sent_count')).fontSize(12)
            .fontColor($r('app.color.text_secondary'))
          Button($r('app.string.clear_history')).height(34).fontSize(14)
            .fontColor($r('app.color.text_primary'))
            .backgroundColor($r('app.color.pink_fill')).borderRadius(9)
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%').height(54)
    }
    .width('100%').height('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor($r('app.color.page_background'))
      if (this.activeDialog !== '') {
        Column() {
          Column({ space: 12 }) {
            if (this.activeDialog === 'network') {
              Text($r('app.string.network_settings')).fontSize(22)
                .fontWeight(FontWeight.Bold)
              Row({ space: 10 }) {
                Text($r('app.string.wifi_gateway')).fontSize(16).width(130)
                TextInput({ placeholder: $r('app.string.ip_hint') })
                  .width(300).height(42)
              }
              Row({ space: 10 }) {
                Text($r('app.string.base_delay')).fontSize(16).width(130)
                TextInput({ text: '60' }).width(100).height(42)
                Text($r('app.string.seconds')).fontSize(16)
              }
            } else if (this.activeDialog === 'can') {
              Text($r('app.string.can_settings')).fontSize(22)
                .fontWeight(FontWeight.Bold)
              Row({ space: 10 }) {
                Text($r('app.string.can_id')).fontSize(16)
                TextInput({ text: this.canIdInput, placeholder: $r('app.string.can_id_hint') })
                  .width(180).height(42)
                  .onChange((value: string) => {
                    this.canIdInput = value;
                    this.canIdError = '';
                  })
              }
              if (this.canIdError !== '') {
                Text(this.canIdError).fontSize(14)
                  .fontColor($r('app.color.failure'))
              }
            } else if (this.activeDialog === 'baseband') {
              Text($r('app.string.test_baseband')).fontSize(22)
                .fontWeight(FontWeight.Bold)
              Text($r('app.string.info_waiting')).fontSize(17)
            } else if (this.activeDialog === 'bluetooth') {
              Text($r('app.string.test_bluetooth')).fontSize(22)
                .fontWeight(FontWeight.Bold)
              Text($r('app.string.bluetooth_disconnected')).fontSize(17)
            } else if (this.activeDialog === 'gps') {
              Text($r('app.string.test_gps')).fontSize(22)
                .fontWeight(FontWeight.Bold)
              Text($r('app.string.gps_waiting')).fontSize(17)
            } else {
              Text($r('app.string.test_cpcomm')).fontSize(22)
                .fontWeight(FontWeight.Bold)
              Text($r('app.string.cpcomm_unconfigured')).fontSize(17)
            }
            Row({ space: 12 }) {
              Blank()
              if (this.activeDialog === 'network') {
                Button($r('app.string.confirm')).onClick(() => {
                  this.activeDialog = '';
                })
              } else if (this.activeDialog === 'can') {
                Button($r('app.string.confirm')).onClick(() => {
                  const value = this.canIdInput.trim();
                  if (!/^[0-9A-Fa-f]+$/.test(value)) {
                    this.canIdError = '请输入有效的十六进制数（0-9、A-F）';
                    return;
                  }
                  const id = parseInt(value, 16);
                  if (id > 0x7FF) {
                    this.canIdError = 'CAN ID 范围为 0x000–0x7FF';
                    return;
                  }
                  this.canId = id.toString(16).toUpperCase();
                  this.activeDialog = '';
                })
              }
              Button($r('app.string.close')).onClick(() => {
                this.activeDialog = '';
              })
            }
            .width('100%')
          }
          .width(520).padding(22)
          .backgroundColor($r('app.color.surface')).borderRadius(14)
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor($r('app.color.dialog_scrim'))
      }
    }
    .width('100%').height('100%')
  }
}
