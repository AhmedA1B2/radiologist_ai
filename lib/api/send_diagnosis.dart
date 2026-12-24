import 'package:flutter/material.dart';
import 'package:radiologist_ai/api/crud.dart';
import 'package:radiologist_ai/api/links.dart';
import 'package:radiologist_ai/core/app_strings.dart';

Crud _crud = Crud();

class SendDiagnosis {
  Future<bool> addDiagnosi(
    BuildContext context,
    String patientId,
    String date,
    String pdfPath,
    String imagePath,
  ) async {
    
    if (patientId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('enter_patient_id')),
        ),
      );

      return false;
    }

    try {
      final response = await _crud.postRequestWithFiles(
        linkAiResultAdd,
        {
          "patient_id": patientId,
          "date": date,
        },
        pdfPath,
        imagePath,
      );

      if (response != null &&
          response['status'] == "success") {

        return true;

      } else {

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.t('diagnosis_save_rejected')),
          ),
        );

        return false;
      }

    } catch (e) {

      print("catch error ====> $e");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('diagnosis_save_failed', params: {'error': e})),
        ),
      );

      return false;
    }
  }
}