import unittest
from unittest.mock import patch, mock_open
import sys

# Import the module containing the functions to be tested
sys.path.insert(0, ".")  # Assuming the script is in the current directory
from lint import check_for_secrets, main

forbidden_mocks = {
    "secret": """
apiVersion: v1
kind: Secret
metadata:
  name: my-secret
stringData:
  username: asdf
  password: asdf
    """,
    "endpoints": """
apiVersion: v1
kind: Endpoints
metadata:
  name: my-endpoints
subsets:
- addresses:
  - ip: 192.168.1.1
    """,
}

allowed_mocks = {
    "deployment": """
apiVersion: v1
kind: Deployment
metadata:
  name: my-deployment
spec:
  replicas: 1
    """
}

combined_forbidden_mocks = {
    "deployment_secret": forbidden_mocks["secret"]
    + "\n---\n"
    + allowed_mocks["deployment"],
}


class TestCheckForSecrets(unittest.TestCase):
    def test_forbidden_mocks(self):
        for key, value in forbidden_mocks.items():
            with self.subTest(key=key):
                # Patch the open function to return our mock file content
                with patch("builtins.open", mock_open(read_data=value)):
                    print("Test output:")
                    result = check_for_secrets("test.yaml")
                    print()
                    self.assertTrue(
                        result, f"Should return True for a file containing {key} kind"
                    )

    def test_combined_forbidden_mocks(self):
        for key, value in combined_forbidden_mocks.items():
            with self.subTest(key=key):
                # Patch the open function to return our mock file content
                with patch("builtins.open", mock_open(read_data=value)):
                    print("Test output:")
                    result = check_for_secrets("test.yaml")
                    print()
                    self.assertTrue(
                        result, f"Should return True for a file containing {key} kind"
                    )

    def test_allowed_mocks(self):
        for key, value in allowed_mocks.items():
            with self.subTest(key=key):
                # Patch the open function to return our mock file content
                with patch("builtins.open", mock_open(read_data=value)):
                    result = check_for_secrets("test.yaml")
                    self.assertFalse(
                        result, f"Should return False for a file containing {key} kind"
                    )


if __name__ == "__main__":
    unittest.main()
