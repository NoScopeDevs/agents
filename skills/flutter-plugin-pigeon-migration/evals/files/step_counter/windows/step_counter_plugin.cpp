#include "step_counter_plugin.h"

#include <flutter/event_stream_handler_functions.h>
#include <flutter/standard_method_codec.h>

namespace step_counter {

void StepCounterPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  auto plugin = std::make_unique<StepCounterPlugin>();
  StepCounterApi::SetUp(registrar->messenger(), plugin.get());

  plugin->steps_channel_ =
      std::make_unique<flutter::EventChannel<flutter::EncodableValue>>(
          registrar->messenger(), "dev.example/step_counter/steps",
          &flutter::StandardMethodCodec::GetInstance());

  StepCounterPlugin* raw = plugin.get();
  plugin->steps_channel_->SetStreamHandler(
      std::make_unique<flutter::StreamHandlerFunctions<flutter::EncodableValue>>(
          [raw](const flutter::EncodableValue* arguments,
                std::unique_ptr<flutter::EventSink<flutter::EncodableValue>>&& events)
              -> std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>> {
            raw->sink_ = std::move(events);
            // Windows has no pedometer; report that once and keep the stream open.
            raw->sink_->Success(flutter::EncodableValue(flutter::EncodableMap{
                {flutter::EncodableValue("type"), flutter::EncodableValue("error")},
                {flutter::EncodableValue("message"),
                 flutter::EncodableValue("No pedometer on this device")},
            }));
            return nullptr;
          },
          [raw](const flutter::EncodableValue* arguments)
              -> std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>> {
            raw->sink_.reset();
            return nullptr;
          }));

  registrar->AddPlugin(std::move(plugin));
}

StepCounterPlugin::StepCounterPlugin() {}

StepCounterPlugin::~StepCounterPlugin() {}

ErrorOr<bool> StepCounterPlugin::IsAvailable() { return false; }

ErrorOr<int64_t> StepCounterPlugin::GetStepsToday() { return 0; }

}  // namespace step_counter
